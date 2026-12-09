# Shared service definition; host disks, identity, ingress and secrets are separate.
{ config, lib, pkgs, ... }:
{
  options.commonground.server.matrixServerName = lib.mkOption {
    type = lib.types.str;
    description = "Stable Matrix server identity; choose once before retaining data.";
  };

  config = {
    networking.firewall.enable = true;
    users.groups.commonground = {};
    users.users.commonground = {
      isSystemUser = true;
      group = "commonground";
    };

    services.postgresql = {
      enable = true;
      settings.listen_addresses = lib.mkForce "";
      authentication = lib.mkForce ''
        local all all peer
      '';
      # Use NixOS's idempotent ordinary database provisioning. Synapse needs
      # a C-locale database created from template0, which ensureDatabases cannot express.
      ensureDatabases = [ "commonground" ];
      ensureUsers = [{ name = "commonground"; ensureDBOwnership = true; }];
      # Synapse-specific first-install SQL; future schema changes use reviewed migrations.
      initialScript = pkgs.writeText "commonground-db-init.sql" ''
        CREATE ROLE "matrix-synapse" LOGIN;
        CREATE DATABASE "matrix-synapse" OWNER "matrix-synapse"
          TEMPLATE template0 LC_COLLATE "C" LC_CTYPE "C";
        REVOKE CONNECT ON DATABASE "matrix-synapse" FROM PUBLIC;
      '';
    };

    services.matrix-synapse = {
      enable = true;
      enableRegistrationScript = lib.mkDefault false;
      settings = {
        server_name = config.commonground.server.matrixServerName;
        database = {
          name = "psycopg2";
          args = {
            database = "matrix-synapse";
            user = "matrix-synapse";
            host = "/run/postgresql";
          };
        };
        listeners = [{
          port = 8008;
          type = "http";
          tls = false;
          x_forwarded = false;
          bind_addresses = [ "127.0.0.1" ];
          resources = [{ names = [ "client" ]; }];
        }];
        enable_registration = false;
        allow_guest_access = false;
        federation_domain_whitelist = [];
        trusted_key_servers = [];
        url_preview_enabled = false;
        enable_media_repo = false;
        report_stats = false;
        presence.enabled = false;
      };
    };
    # Run ACL reconciliation after the native ensureDatabases/ensureUsers setup.
    # Do not start application services until the database privacy boundary is ready.
    systemd.services.postgresql-setup.script = lib.mkAfter ''
      psql -d postgres -v ON_ERROR_STOP=1 -c 'REVOKE CONNECT ON DATABASE commonground FROM PUBLIC'
      psql -d postgres -v ON_ERROR_STOP=1 -c 'REVOKE CONNECT ON DATABASE "matrix-synapse" FROM PUBLIC'
    '';
    systemd.services.matrix-synapse = {
      requires = [ "postgresql.service" "postgresql-setup.service" ];
      after = [ "postgresql.service" "postgresql-setup.service" ];
    };
  };
}
