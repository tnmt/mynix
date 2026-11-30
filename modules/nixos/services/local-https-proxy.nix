# NixOS backend for mynix.services.localHttpsProxy: shared options live
# in modules/common/local-https-proxy.nix; this wires `services.caddy`.
{
  config,
  lib,
  ...
}:
let
  cfg = config.mynix.services.localHttpsProxy;

  acmeVhosts = lib.filterAttrs (_: vh: vh.acmeDomain != null) cfg.virtualHosts;
  acmeDomains = lib.unique (lib.mapAttrsToList (_: vh: vh.acmeDomain) acmeVhosts);
  certDir = domain: config.security.acme.certs.${domain}.directory;
in
{
  imports = [ ../../common/local-https-proxy.nix ];

  options.mynix.services.localHttpsProxy = {
    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Open ports 80/443 in the system firewall.";
    };

    virtualHosts = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options.acmeDomain = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = "t3-dahlia.mesh.tnmt.info";
            description = ''
              Issue a publicly trusted certificate for this name through Let's Encrypt
              (Cloudflare DNS-01) instead of using Caddy's internal CA. DNS-01 is needed
              because the name resolves to a NetBird address that Let's Encrypt cannot reach.
            '';
          };
        }
      );
    };

    acmeEmail = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Contact address registered with Let's Encrypt. Without it, expiry and
        renewal-failure notices are never delivered.
      '';
    };

    cloudflareTokenSecret = lib.mkOption {
      type = lib.types.str;
      default = "cloudflare_tnmt_dns_api_token";
      description = "sops secret holding the Cloudflare API token (Zone:DNS:Edit) used for DNS-01.";
    };
  };

  config = lib.mkMerge [
    {
      # services.caddy runs with HOME=/var/lib/caddy, so the internal CA
      # lands under its XDG data dir.
      mynix.services.localHttpsProxy.caddyRootCA = "/var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt";
    }

    (lib.mkIf cfg.enable {
      services.caddy = {
        enable = true;
        virtualHosts = lib.mapAttrs (_name: vh: {
          extraConfig = ''
            ${
              if vh.acmeDomain == null then
                "tls internal"
              else
                "tls ${certDir vh.acmeDomain}/fullchain.pem ${certDir vh.acmeDomain}/key.pem"
            }
            reverse_proxy ${vh.upstream}
            ${vh.extraConfig}
          '';
        }) cfg.virtualHosts;
      };

      networking.firewall = lib.mkIf cfg.openFirewall {
        allowedTCPPorts = [
          80
          443
        ];
      };
    })

    (lib.mkIf (cfg.enable && acmeDomains != [ ]) {
      sops.secrets.${cfg.cloudflareTokenSecret} = { };
      sops.templates."cloudflare-dns-credentials".content = ''
        CLOUDFLARE_DNS_API_TOKEN=${config.sops.placeholder.${cfg.cloudflareTokenSecret}}
      '';

      security.acme = {
        acceptTerms = true;
        defaults.email = cfg.acmeEmail;
        certs = lib.genAttrs acmeDomains (_: {
          dnsProvider = "cloudflare";
          environmentFile = config.sops.templates."cloudflare-dns-credentials".path;
          group = config.services.caddy.group;
          reloadServices = [ "caddy.service" ];
        });
      };

      # 証明書の発行後に起動させたい。ただし初回デプロイでは、この順序付けが
      # あっても Caddy が先に起動して失敗した実績がある。その場合は発行完了後に
      # `systemctl restart caddy` で復旧する。
      systemd.services.caddy = {
        wants = map (d: "acme-finished-${d}.target") acmeDomains;
        after = map (d: "acme-finished-${d}.target") acmeDomains;
      };
    })
  ];
}
