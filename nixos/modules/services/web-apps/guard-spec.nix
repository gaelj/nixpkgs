{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    getExe
    getExe'
    literalExpression
    mapAttrs'
    mkEnableOption
    mkIf
    mkOption
    mkPackageOption
    nameValuePair
    optional
    optionalAttrs
    optionalString
    types
    ;
  cfg = config.services.guard-spec;

  boolToString = b: if b then "true" else "false";

  formats = pkgs.formats.keyValue { };

  # Non-secret environment. Every secret is referenced through guard-spec's
  # native NAME_FILE= resolution (internal/secrets), so secret values never
  # enter the Nix store; the files live outside it (e.g. agenix on /run).
  commonEnv = {
    GUARD_ENV = if cfg.dev then "dev" else "production";
    DATABASE_URL = cfg.database.url;
    PGPASSWORD_FILE = cfg.database.appPasswordFile;
  }
  // optionalAttrs (cfg.contentKekFile != null) { CONTENT_KEK_FILE = cfg.contentKekFile; }
  // cfg.extraEnvironment;

  controlPlaneEnv =
    commonEnv
    // {
      LISTEN_ADDR = cfg.controlPlane.listenAddress;
      METRICS_ADDR = cfg.controlPlane.metricsAddress;
      JWT_SECRET_FILE = cfg.controlPlane.jwtSecretFile;
      GATEWAY_URL = cfg.controlPlane.gatewayUrl;
    }
    // optionalAttrs (cfg.gateway.upstream.url != "") {
      UPSTREAM_LLM_URL = cfg.gateway.upstream.url;
    }
    // {
      UPSTREAM_KEY_ORGS = cfg.gateway.upstream.keyOrgs;
      UPSTREAM_ALLOW_PRIVATE = boolToString cfg.gateway.upstream.allowPrivate;
      ALLOWED_ORIGINS = lib.concatStringsSep "," cfg.controlPlane.allowedOrigins;
      TRUSTED_PROXIES = lib.concatStringsSep "," cfg.controlPlane.trustedProxies;
      PUBLIC_BASE_URL = cfg.controlPlane.publicBaseUrl;
      AUDIT_STORE_CONTENT = boolToString cfg.gateway.auditStoreContent;
    }
    // optionalAttrs (cfg.controlPlane.mfaEncKeyFile != null) {
      MFA_ENC_KEY_FILE = cfg.controlPlane.mfaEncKeyFile;
    }
    // optionalAttrs (cfg.controlPlane.auditSigningKeyFile != null) {
      AUDIT_SIGNING_KEY_FILE = cfg.controlPlane.auditSigningKeyFile;
    }
    // optionalAttrs (cfg.controlPlane.adminPasswordFile != null) {
      ADMIN_EMAIL = cfg.controlPlane.adminEmail;
      ADMIN_PASSWORD_FILE = cfg.controlPlane.adminPasswordFile;
    };

  # Detector files and the ONNX Runtime library. Both the gateway and the
  # doctor need them, otherwise the doctor reports the detectors as missing.
  modelEnv =
    {
      MODEL_DIR = if cfg.models.path != null then toString cfg.models.path else "${cfg.dataDir}/models";
      MODELS_MANIFEST = "${cfg.package}/share/guard-spec/models/manifest.yaml";
    }
    // optionalAttrs (cfg.package.passthru ? onnxRuntimeLib) {
      # ONNX Runtime is dlopen()ed at runtime, so the library lives outside the
      # derivation closure and has to be handed over by path.
      ONNXRUNTIME_LIB = cfg.package.passthru.onnxRuntimeLib;
    };

  gatewayEnv =
    commonEnv
    // modelEnv
    // {
      LISTEN_ADDR = cfg.gateway.listenAddress;
      METRICS_ADDR = cfg.gateway.metricsAddress;
      DETECTOR_LAYERS = cfg.gateway.detectorLayers;
    }
    // optionalAttrs (cfg.gateway.upstream.url != "") {
      UPSTREAM_LLM_URL = cfg.gateway.upstream.url;
    }
    // {
      UPSTREAM_KEY_ORGS = cfg.gateway.upstream.keyOrgs;
      UPSTREAM_ALLOW_PRIVATE = boolToString cfg.gateway.upstream.allowPrivate;
      AUDIT_STORE_CONTENT = boolToString cfg.gateway.auditStoreContent;
    }
    // optionalAttrs (cfg.gateway.upstream.llmKeyFile != null) {
      UPSTREAM_LLM_KEY_FILE = cfg.gateway.upstream.llmKeyFile;
    }
    // optionalAttrs (cfg.gateway.adminTokenFile != null) {
      GATEWAY_ADMIN_TOKEN_FILE = cfg.gateway.adminTokenFile;
    }
    // mapAttrs' (
      name: path: nameValuePair "UPSTREAM_KEY_${lib.toUpper name}_FILE" path
    ) cfg.gateway.upstream.keys;

  envFile = name: env: formats.generate "guard-spec-${name}.env" env;

  # Migrations must run as a superuser (004 does CREATE ROLE, and the
  # extensions need it too). With a local cluster the unit connects over the
  # Unix socket with peer auth as the postgres OS user; Group=guard-spec
  # additionally lets the ALTER ROLE step read group-readable secret files.
  # The app password is (re-)set after every run, mirroring
  # deploy/postgres/set-app-password.sh from upstream compose.
  migrateScript =
    let
      localSocket = cfg.database.superuserPasswordFile == null;
      dsn = "postgres://${cfg.database.superuser}@${
        if localSocket then "" else "${cfg.database.host}:${toString cfg.database.port}"
      }/${cfg.database.name}?sslmode=${cfg.database.sslMode}${optionalString localSocket "&host=/run/postgresql"}";
    in
    pkgs.writeShellScript "guard-spec-migrate" ''
      set -eu
      ${optionalString (
        !localSocket
      ) ''export PGPASSWORD="$(cat ${cfg.database.superuserPasswordFile})"''}
      ${getExe pkgs.go-migrate} -path ${cfg.package}/share/guard-spec/migrations -database ${lib.escapeShellArg dsn} up
      app_password="$(cat ${cfg.database.appPasswordFile})"
      if [ ''${#app_password} -lt 12 ]; then
        echo "guard-spec: database.appPasswordFile must hold at least 12 characters (upstream set-app-password.sh refuses weaker ones)" >&2
        exit 1
      fi
      # psql does not interpolate :variables in -c commands, so send the
      # statement through stdin, where psql variable substitution applies.
      printf '%s\n' "ALTER ROLE guardspec_app WITH PASSWORD :'app_password';" |
        ${getExe' config.services.postgresql.package "psql"} ${lib.escapeShellArg dsn} \
          -v ON_ERROR_STOP=1 \
          -v app_password="$app_password"
    '';

  hardening = {
    NoNewPrivileges = true;
    PrivateTmp = true;
    ProtectSystem = "strict";
    ProtectHome = true;
    CapabilityBoundingSet = "";
    LockPersonality = true;
    MemoryDenyWriteExecute = true;
    RestrictNamespaces = true;
    RestrictRealtime = true;
    SystemCallFilter = [ "@system-service" ];
    SystemCallErrorNumber = "EPERM";
    Restart = "on-failure";
    RestartSec = 5;
  };

  appService =
    name:
    {
      env,
      extraServiceConfig ? { },
    }:
    {
      description = "guard-spec ${name}";
      after = [
        "network-online.target"
        "guard-spec-migrate.service"
      ]
      ++ optional cfg.postgres.enable "postgresql.service"
      ++ optional cfg.models.enable "guard-spec-models-init.service";

      requires = [
        "guard-spec-migrate.service"
      ]
      ++ optional cfg.postgres.enable "postgresql.service"
      ++ optional cfg.models.enable "guard-spec-models-init.service";

      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];

      preStart = ''
        mkdir -p ${cfg.dataDir}/models
        chmod 0750 ${cfg.dataDir}/models
      '';

      serviceConfig = {
        User = "guard-spec";
        Group = "guard-spec";
        StateDirectory = baseNameOf cfg.dataDir;
        ReadWritePaths = [ cfg.dataDir ];
        EnvironmentFile = [
          (envFile name env)
        ]
        ++ cfg.extraEnvironmentFiles;
        ExecStart = getExe' cfg.package name;
      }
      // hardening
      // extraServiceConfig;
    };

in
{
  # ------------------------------------------------------------------ options

  options.services.guard-spec = {
    enable = mkEnableOption ''
      guard-spec: an OpenAI/Anthropic-compatible LLM security gateway with an
      admin control plane (https://github.com/guard-spec/guard-spec)
    '';

    package = mkPackageOption pkgs "guard-spec" { };

    dev = mkEnableOption "development mode (GUARD_ENV=dev, relaxed secret checks); leave off for production";

    dataDir = mkOption {
      type = types.path;
      default = "/var/lib/guard-spec";
      description = "State directory; detector models live in `models/' below it.";
    };

    contentKekFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      example = literalExpression "config.age.secrets.guard-spec-content-kek.path";
      description = ''
        File with the base64 32-byte content key-encryption key (the same
        value for gateway and control plane). Needed once audit content is
        stored; back it up — content is unreadable without it. Supports
        rotation as `2026-11:<key>,2026-05:<old>'.
      '';
    };

    extraEnvironment = mkOption {
      type = types.attrsOf types.str;
      default = { };
      example = literalExpression ''{ TELEGRAM_POLLING = "true"; SMTP_FROM = "guard@@example.com"; }'';
      description = ''
        Extra KEY=value environment for all guard-spec units. Optional
        guard-spec settings (alert channels, OTEL, retention, rate limits,
        scan cache, OIDC client secrets, ...) are set here; anything secret
        should be a NAME_FILE line pointing at a file, with the file itself
        added to {option}`extraEnvironmentFiles`.
      '';
    };

    extraEnvironmentFiles = mkOption {
      type = types.listOf types.path;
      default = [ ];
      example = literalExpression "[ config.age.secrets.guard-spec-env.path ]";
      description = "Additional EnvironmentFile= paths for every guard-spec unit.";
    };

    database = {
      url = mkOption {
        type = types.str;
        default = "postgres://guardspec_app@127.0.0.1:5432/guardspec?sslmode=disable";
        apply =
          url:
          lib.warnIf (builtins.match ".*/.*:.*@.*" url != null) ''
            services.guard-spec.database.url looks like it embeds a password; guard-spec reads the password from PGPASSWORD_FILE, never from the URL.
          '' url;
        description = ''
          DATABASE_URL for the gateway and control plane. Never include a
          password: it comes from {option}`appPasswordFile` via
          `PGPASSWORD_FILE`.
        '';
      };

      name = mkOption {
        type = types.str;
        default = "guardspec";
        description = "Database name (ensured when {option}`postgres.enable' is set).";
      };

      host = mkOption {
        type = types.str;
        default = "127.0.0.1";
        description = "PostgreSQL host used by the migration unit.";
      };

      port = mkOption {
        type = types.port;
        default = 5432;
        description = "PostgreSQL port used by the migration unit.";
      };

      sslMode = mkOption {
        type = types.enum [
          "disable"
          "allow"
          "prefer"
          "require"
          "verify-ca"
          "verify-full"
        ];
        default = "disable";
        description = "sslmode of the migration DSN.";
      };

      superuser = mkOption {
        type = types.str;
        default = "postgres";
        description = ''
          Superuser role for the migration unit: guard-spec migrations do
          CREATE ROLE and CREATE EXTENSION. With a local cluster the unit runs
          as the `postgres' OS user over the Unix socket (peer auth, no
          password needed); for a remote cluster set
          {option}`superuserPasswordFile` and adapt
          {option}`services.guard-spec.database.url` to the same host.
        '';
      };

      superuserPasswordFile = mkOption {
        type = types.nullOr types.path;
        default = null;
        description = "File with the superuser password; null means local socket peer auth.";
      };

      appPasswordFile = mkOption {
        type = types.path;
        example = literalExpression "config.age.secrets.guard-spec-app-db-password.path";
        description = ''
          File with the `guardspec_app' role password (at least 12 characters,
          upstream requires 12). The role itself is created by migration 004
          with PASSWORD NULL; the migration unit sets this password after
          every run. With a local cluster the migration unit runs as the
          postgres user with Group=guard-spec, so make the file group-readable
          (mode 0440) for it.
        '';
      };
    };

    postgres.enable = mkEnableOption ''
      a local PostgreSQL cluster for guard-spec (the database is ensured; the
      app role and schema are created by the guard-spec migrations)
    '';

    controlPlane = {
      listenAddress = mkOption {
        type = types.str;
        default = "127.0.0.1:8081";
        example = "0.0.0.0:8081";
        description = "LISTEN_ADDR of the control plane (admin SPA + API).";
      };

      metricsAddress = mkOption {
        type = types.str;
        default = "127.0.0.1:9091";
        description = "METRICS_ADDR (Prometheus) of the control plane.";
      };

      jwtSecretFile = mkOption {
        type = types.path;
        example = literalExpression "config.age.secrets.guard-spec-jwt-secret.path";
        description = "File with the session JWT signing secret (at least 32 bytes).";
      };

      mfaEncKeyFile = mkOption {
        type = types.nullOr types.path;
        default = null;
        example = literalExpression "config.age.secrets.guard-spec-mfa-enc-key.path";
        description = ''
          File with the base64 32-byte key encrypting stored TOTP secrets.
          Required as soon as users enable 2FA; losing it disables 2FA for
          every account.
        '';
      };

      auditSigningKeyFile = mkOption {
        type = types.nullOr types.path;
        default = null;
        example = literalExpression "config.age.secrets.guard-spec-audit-signing-key.path";
        description = "File with the base64 Ed25519 seed signing the activity-log hash chain.";
      };

      adminEmail = mkOption {
        type = types.str;
        default = "admin@localhost";
        description = "Email of the bootstrap owner account (created only when adminPasswordFile is set).";
      };

      adminPasswordFile = mkOption {
        type = types.nullOr types.path;
        default = null;
        example = literalExpression "config.age.secrets.guard-spec-admin-password.path";
        description = "File with the first owner's password; null means no bootstrap account.";
      };

      publicBaseUrl = mkOption {
        type = types.str;
        default = "";
        example = "https://guard.example.com";
        description = ''
          PUBLIC_BASE_URL: external origin used for OIDC callback URLs. Set it
          to the HTTPS origin your reverse proxy serves the control plane on.
        '';
      };

      allowedOrigins = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [ "https://guard.example.com" ];
        description = ''
          ALLOWED_ORIGINS (browser origins that may call the API). Include the
          origin(s) the reverse proxy serves this control plane on.
        '';
      };

      trustedProxies = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [
          "127.0.0.1/32"
          "::1/128"
        ];
        description = "CIDRs whose X-Forwarded-For values are believed (client addresses in audit rows). With a reverse proxy on this host, the loopback ranges are the usual value.";
      };

      gatewayUrl = mkOption {
        type = types.str;
        default = "http://127.0.0.1:8080";
        description = "Where the Models page reads the gateway's /ready (server-side).";
      };
    };

    gateway = {
      listenAddress = mkOption {
        type = types.str;
        default = "127.0.0.1:8080";
        example = "0.0.0.0:8080";
        description = "LISTEN_ADDR of the OpenAI/Anthropic-compatible API gateway.";
      };

      metricsAddress = mkOption {
        type = types.str;
        default = "127.0.0.1:9090";
        description = "METRICS_ADDR (Prometheus) of the gateway.";
      };

      detectorLayers = mkOption {
        type = types.enum [
          "l1"
          "l1,l2"
          "l1,l2,l3"
        ];
        default = "l1";
        description = ''
          DETECTOR_LAYERS. Note: the nixpkgs package builds the gateway
          without the `onnx' tag, so the ONNX-based L2/L3 detectors cannot run
          and traffic only gets L1 screening; keep `l1' unless the package is
          rebuilt with ONNX Runtime support.
        '';
      };

      auditStoreContent = mkOption {
        type = types.bool;
        default = false;
        description = "AUDIT_STORE_CONTENT: keep scanned content in audit rows (encrypted with contentKekFile) instead of hashes only.";
      };

      adminTokenFile = mkOption {
        type = types.nullOr types.path;
        default = null;
        example = literalExpression "config.age.secrets.guard-spec-admin-token.path";
        description = "File with the bearer token for POST /admin/models/reload; null disables the endpoint (SIGHUP reload always works).";
      };

      upstream = {
        url = mkOption {
          type = types.str;
          default = "";
          example = "http://inference-host:8080/v1";
          description = "Base URL of the default OpenAI-compatible upstream; empty means stub responses.";
        };

        llmKeyFile = mkOption {
          type = types.nullOr types.path;
          default = null;
          example = literalExpression "config.age.secrets.guard-spec-upstream-key.path";
          description = "File with the UPSTREAM_LLM_KEY bearer token for the default upstream.";
        };

        keys = mkOption {
          type = types.attrsOf types.path;
          default = { };
          example = literalExpression "{ main = config.age.secrets.guard-spec-upstream-key-main.path; }";
          description = ''
            Named per-org routing keys; a name `main' becomes
            `UPSTREAM_KEY_MAIN_FILE` (names must be
            letters/digits/underscore). Orgs may only select variables listed
            in {option}`keyOrgs`.
          '';
        };

        keyOrgs = mkOption {
          type = types.str;
          default = "";
          example = "UPSTREAM_KEY_MAIN=*";
          description = ''
            UPSTREAM_KEY_ORGS allowlist mapping key variables to org UUIDs,
            e.g. `UPSTREAM_KEY_MAIN=<org-uuid>' or `UPSTREAM_KEY_MAIN=*' for
            single-team stacks. Set identically for gateway and control plane.
          '';
        };

        allowPrivate = mkOption {
          type = types.bool;
          default = false;
          description = "UPSTREAM_ALLOW_PRIVATE: let org-defined upstreams reach loopback and private addresses (only with trusted org admins).";
        };
      };
    };

    models = {
      enable = mkEnableOption ''
        a oneshot `models init' pre-fetch of detector models into
        {option}`dataDir'/models (only meaningful with an ONNX-enabled gateway
        build; see gateway.detectorLayers)
      '';

      path = mkOption {
        type = types.nullOr types.path;
        default = null;
        example = literalExpression "pkgs.guard-spec-models";
        description = ''
          Pre-fetched model tree in the `models pull' layout
          (`cache/<name>/<version>/`), used verbatim as MODEL_DIR. When set,
          the boot-time pre-fetch ({option}`models.enable`) is not needed and
          the models stay in the store instead of a mutable directory.
        '';
      };

      mirror = mkOption {
        type = types.str;
        default = "";
        description = "MODELS_MIRROR: release-asset mirror tried before Hugging Face.";
      };

      hfTokenFile = mkOption {
        type = types.nullOr types.path;
        default = null;
        description = "File with an optional Hugging Face token (HF_TOKEN_FILE).";
      };
    };

    doctor = {
      enable = mkEnableOption "a periodic guard-spec doctor self-check (journal + timer)";

      onCalendar = mkOption {
        type = types.str;
        default = "hourly";
        example = "*:0/15";
        description = "OnCalendar schedule for the doctor run.";
      };

      strict = mkOption {
        type = types.bool;
        default = false;
        description = "Pass --strict so warnings fail the run.";
      };
    };
  };

  # -------------------------------------------------------------------- config

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.gateway.auditStoreContent -> cfg.contentKekFile != null;
        message = "services.guard-spec.contentKekFile is required when gateway.auditStoreContent is set";
      }
      {
        assertion = builtins.all (n: builtins.match "[A-Za-z0-9_]+" n != null) (
          builtins.attrNames cfg.gateway.upstream.keys
        );
        message = "services.guard-spec.gateway.upstream.keys names must be letters, digits or underscores";
      }
    ];

    users.users.guard-spec = {
      isSystemUser = true;
      group = "guard-spec";
      home = cfg.dataDir;
      description = "guard-spec service user";
    };
    users.groups.guard-spec = { };

    services.postgresql = mkIf cfg.postgres.enable {
      enable = true;
      ensureDatabases = [ cfg.database.name ];
    };

    # Peer-auth migrations run as the postgres OS user; the ALTER ROLE step
    # reads the app password file through the guard-spec group.
    systemd.services.guard-spec-migrate = {
      description = "guard-spec database migrations and app role password";
      # Target, not postgresql.service: ensureDatabases/ensureUsers are run by
      # postgresql-setup.service, which postgresql.target pulls in and waits
      # for. Depending on the server alone lets the migration run before the
      # database exists.
      after = [ "network-online.target" ] ++ optional cfg.postgres.enable "postgresql.target";
      requires = optional cfg.postgres.enable "postgresql.target";
      wants = [ "network-online.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = if cfg.database.superuserPasswordFile == null then "postgres" else "guard-spec";
        Group = "guard-spec";
        ExecStart = migrateScript;
        StartLimitIntervalSec = 0;
      }
      // hardening
      // {
        # Migrations touch no writable paths (store inputs, Unix socket/TCP).
        ReadWritePaths = [ ];
        # go toolchain needs exec-permitted memory only, but psql reads
        # /run/postgresql: keep the default mounts.
      };
    };

    systemd.services.guard-spec-models-init = mkIf (cfg.models.enable && cfg.models.path == null) {
      description = "guard-spec detector model pre-fetch";
      after = [
        "network-online.target"
        "guard-spec-migrate.service"
      ];
      wants = [ "network-online.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = "guard-spec";
        Group = "guard-spec";
        StateDirectory = baseNameOf cfg.dataDir;
        ReadWritePaths = [ cfg.dataDir ];
        StartLimitIntervalSec = 0;
        EnvironmentFile = [
          (envFile "models-init" (
            optionalAttrs (cfg.models.mirror != "") { MODELS_MIRROR = cfg.models.mirror; }
            // optionalAttrs (cfg.models.hfTokenFile != null) { HF_TOKEN_FILE = cfg.models.hfTokenFile; }
          ))
        ]
        ++ cfg.extraEnvironmentFiles;
        ExecStart = "${getExe' cfg.package "models"} init -manifest ${cfg.package}/share/guard-spec/models/manifest.yaml -dir ${cfg.dataDir}/models";
      }
      // hardening
      // {
        Restart = "no";
      };
    };

    systemd.services.guard-spec-control-plane = appService "control-plane" {
      env = controlPlaneEnv;
    };

    systemd.services.guard-spec-gateway = appService "gateway" {
      env = gatewayEnv;
      extraServiceConfig.ExecReload = "${getExe' pkgs.util-linux "kill"} -s HUP $MAINPID";
    };

    systemd.services.guard-spec-doctor = mkIf cfg.doctor.enable {
      description = "guard-spec doctor self-check";
      after = [ "guard-spec-control-plane.service" ];
      # The doctor reads PGPASSWORD itself (pgx resolves that variable);
      # unlike the gateway and control plane it does not expand
      # PGPASSWORD_FILE, so feed it from the file.
      script = ''
        if [ -z "''${PGPASSWORD:-}" ] && [ -n "''${PGPASSWORD_FILE:-}" ]; then
          PGPASSWORD="$(${pkgs.coreutils}/bin/cat "$PGPASSWORD_FILE")"
          export PGPASSWORD
        fi
        exec ${getExe' cfg.package "doctor"} --json ${optionalString cfg.doctor.strict "--strict"} -migrations ${cfg.package}/share/guard-spec/migrations -manifest ${cfg.package}/share/guard-spec/models/manifest.yaml
      '';
      serviceConfig = {
        Type = "oneshot";
        User = "guard-spec";
        Group = "guard-spec";
        ReadWritePaths = [ ];
        EnvironmentFile = [
          (envFile "doctor" (controlPlaneEnv // modelEnv))
        ]
        ++ cfg.extraEnvironmentFiles;
      }
      // hardening
      // {
        Restart = "no";
      };
    };

    systemd.timers.guard-spec-doctor = mkIf cfg.doctor.enable {
      timerConfig = {
        OnCalendar = cfg.doctor.onCalendar;
        Persistent = true;
      };
      wantedBy = [ "timers.target" ];
    };

    meta.maintainers = [ lib.maintainers.gaelj ];
  };
}
