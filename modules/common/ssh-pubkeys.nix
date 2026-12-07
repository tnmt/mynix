# Catalog of SSH public keys for tnmt's machines.
#
# All entries are *public* keys — safe to commit unencrypted. sops
# encryption would add no confidentiality value here and only add friction.
#
# Structure:
#   hosts.<machine>   — per-machine key (one private key that lives only on
#                       that machine). ed25519 for newly-generated keys;
#                       RSA is retained only where downstream servers lack
#                       ed25519 support.
#   mobile.<host><App> — per-app key on a mobile device. One key per app
#                        because mobile apps sandbox their key storage
#                        (cannot export/share between apps).
#
# How to use:
#   let pubkeys = import ../../modules/common/ssh-pubkeys.nix;
#   in users.users.tnmt.openssh.authorizedKeys.keys = with pubkeys; [
#     hosts.work_mac
#     hosts.dahlia
#     mobile.zfold7SshTerm
#   ];
{
  hosts = {
    # ed25519 per-host keys, generated with `ssh-keygen -t ed25519
    # -a 100` on each machine.
    dahlia = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPzvOWsFZvqwisafP0yU9X4xOl432dwl2t5tG/JqeKKE tnmt@dahlia";
    sunflower = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB6Sd4qopOMGHN2wJYOWciPud8lFWnmTUit8RWLBpC4V tnmt@sunflower";
    sunflower_wsl = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINIK98Iy+8/zRYoc4VRxc2dYCwkhz3i7RVz6DfaQuEN4 tnmt@sunflower";
    # RSA 4096 primary key for sunflower WSL; sunflower_wsl (ed25519) stays as fallback.
    sunflower_wsl_rsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDPKHa81AlZT7nrOTyF7ICp9h028h8l8glYNmwAgrn2L5aUq6gAuKtnIGQ++tvOGpwzLW23yFPt6tCHEblQNsjL6YtHMNe4Hb6EH6hpbRGtSCW5dDnl8NDgiXhuBwV6ApZy43Ys1IiiqJConjTt+7tAwlEkHbMD8rlQO4KtCitMabkei/OHhdNfvkPs0fSxBBl252zY0PChrpPVrgnkJb0QOCi1fCXq4MtCagI907wjx+53UEtR3kWvxPduQQYKqKgcvkXtIFDmvndxz6BcNsobZuxz68FN2/1rVQ3ZjXLCdf1tSsSErm9VcBmsZvgIAeB9d2md7tPCua0MO9b8yMLtu5IxRGTVJO5O0O/eeZFfBW0hVnNeqo1aH9TvVg8Dm2J3H0KdTiXzz0t8nnOop0c9xX0aIyy5cipnsEHerVSWrAj6TJSgkVRcT296FldKvmowtulCUu9Q8qNKuR0E3xNwQDASoWqOqA1Td+CSy1eXRL4JTD8J1wz1In4wEpqtCUS6Z7EKvxMq9UvaPoJYT3+LDs52Xos4MHA6vWJFcLN01wUQD9DTOLDnOI4DJ8zJtCaL+XJAXk7ZacYKEB//D1OMnsB5eUU9iOdC0NiL6DCj0eYkFrkDkdH4txQM92U3bmd0lWxmGuRpqtylouaAuEx40Hq6S5RAfrZVvodWjGWvRQ== tnmt@sunflower-wsl (RSA 4096)";
    hydrangea = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICUZO2rriQloQ/mQADud1tIJRpvcyq8NngULwVTsIqm8 tnmt@hydrangea";
    work_mac = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMEbttselTEO+niVdO0fLRoC8qFRslEVtPpFgsGa7xUQ tnmt@work_mac";
  };

  # Mobile app keys. All entries assumed to share the SSH Term-family
  # MAC-algorithm limitation (see modules/nixos/services/openssh.nix). If a
  # future mobile app supports ETM MACs natively, move it out of this
  # attrset so the workaround does not apply.
  mobile = {
    zfold7SshTerm = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBiX6l6ZOU+EtRG668IEGd4WcVl6cNslyxu8yZIXS68q tnmt@zfold7-ssh-term";
    iphone13miniSshTerm = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPpdh8qwkp4MQ236cZQEdeJHzPBZxDR2mauNRYVVZrn3 tnmt@iphone13mini-ssh-term";
    moshiAndroid = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIK1tJnUMMNbEwS1u9CrZeC7V+la/kqkKJWJsd3mWtRxy tnmt@moshi";
  };
}
