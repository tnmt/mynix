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
    # RSA 4096 primary key for dahlia; dahlia (ed25519) stays as fallback.
    dahlia_rsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCy0X0kBhQpT2aU3bxbNw+WwdyUa9AwPX5av/T1hX0Cb+d+xjbU80xC4vVNh3m4aHcE5Mad7a8fBnrYfAaiJjtRdun6wkAYFvTP8y5E0nyxFNTyw0a1LP3QlLuyNro3izJ2r24Mr807EaBu7i7MNwqKy04Q1VR6upyxQsZNplO1OCI/FEV8/fekuBmyKt0YmvBM3y1pGWGXCHnCwcVtolLMjGfM6BsdgdXhZlGRYwK7Lk7FILog1UfZABLIM2z87BWINoUuM5TTMh3gpJYyFYbtez3iBzJdKTov9YJWgqutHlrrDkSwVWov5q3wl8K3Kxz6OsMDE79RGCcFFBv9vdcDq+GLJPaun5PCQ/Yb+11fGRMS9DlA33YuQhmvmH7hqK14+qna1tOMpsISwtSjZkvWjpZcuzMyC4XthW5tUW+K5U/WWbMFdVq1wV/MAn7XVJXLXBllQFBEoD2el9lndAMUlvcqiKOmEpjEzDZVld91i7t3XGjghgnbjb4arihDRUw4Hu4YjJuU/wNQr2YAAXeiZasAnFPVSjZGUP4IFADNheqqJPWXYmyTeXCyh+R+Mcv3g4CD4HP2KxaE71p+HZxCjnR1tQcUjb1GbK27s06UeTCfZXApiaKQTbJv4koT5reHi3c8+k2xFjL1s9zU2XlwdZz4l2oNHqwUL2fOwm6QWw== tnmt@dahlia (RSA 4096)";
    sunflower = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB6Sd4qopOMGHN2wJYOWciPud8lFWnmTUit8RWLBpC4V tnmt@sunflower";
    sunflower_wsl = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINIK98Iy+8/zRYoc4VRxc2dYCwkhz3i7RVz6DfaQuEN4 tnmt@sunflower";
    # RSA 4096 primary key for sunflower WSL; sunflower_wsl (ed25519) stays as fallback.
    sunflower_wsl_rsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDPKHa81AlZT7nrOTyF7ICp9h028h8l8glYNmwAgrn2L5aUq6gAuKtnIGQ++tvOGpwzLW23yFPt6tCHEblQNsjL6YtHMNe4Hb6EH6hpbRGtSCW5dDnl8NDgiXhuBwV6ApZy43Ys1IiiqJConjTt+7tAwlEkHbMD8rlQO4KtCitMabkei/OHhdNfvkPs0fSxBBl252zY0PChrpPVrgnkJb0QOCi1fCXq4MtCagI907wjx+53UEtR3kWvxPduQQYKqKgcvkXtIFDmvndxz6BcNsobZuxz68FN2/1rVQ3ZjXLCdf1tSsSErm9VcBmsZvgIAeB9d2md7tPCua0MO9b8yMLtu5IxRGTVJO5O0O/eeZFfBW0hVnNeqo1aH9TvVg8Dm2J3H0KdTiXzz0t8nnOop0c9xX0aIyy5cipnsEHerVSWrAj6TJSgkVRcT296FldKvmowtulCUu9Q8qNKuR0E3xNwQDASoWqOqA1Td+CSy1eXRL4JTD8J1wz1In4wEpqtCUS6Z7EKvxMq9UvaPoJYT3+LDs52Xos4MHA6vWJFcLN01wUQD9DTOLDnOI4DJ8zJtCaL+XJAXk7ZacYKEB//D1OMnsB5eUU9iOdC0NiL6DCj0eYkFrkDkdH4txQM92U3bmd0lWxmGuRpqtylouaAuEx40Hq6S5RAfrZVvodWjGWvRQ== tnmt@sunflower-wsl (RSA 4096)";
    # RSA 4096 primary key for hydrangea; hydrangea (ed25519) stays as fallback.
    hydrangea_rsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDITOB1Pm13zIOnhUoavAsm6GSalibSFyqnVEK+1qJH4qIYyNMkZzk/TjT3MjegB3eoh00HaQZIGGz02TmpfNEfZTeeNR3A7ox4bLa9tvgcjW4Oed8g/Ifsl/oQlhrcxG2tQNptpBrVZgx3/wCS4WyJqXO3CoEN+cFI2ihG0gumirjFj1QD/BjaF4FV2bcQ8CTmo1LZ6xaZlmL5u6UoHDASEr7KcDjdwC04wviunqBsaMpqlFCyLjIy0qK2c4H7Er7cwLtT5VBdHjuq/K0Za/jaoJPqgwUETR55qX/atZuxjD9QkbOcIxSP7kna77VDn6hhrs2v9VUOWb/cFPD5pd46JPh7qQ3O83+gtRFF0ybxGDJrayb0e0RmMZHXcxfCdM/AR4l73lYY+hXzFEvQ1EqXQeIr4jGmfceg8K0TsHFbxkQZAJ6q5jZKPgMJbQYkTQJ7xf7WLUOl02HkNOksM3Effcjo6WVL1/KBGmUyf2ubzSdERJix0HGt4U34DoFSo3tecawiT/tHWjtfqD686QC80vWa7KN2DnbYSVWtxdnvkikkZXaTnrmnky9TSEkumixGhWcS3RAO0CTogtDDxERaEMSppr4hg4gO8AQ3h+YO6xvg65lE/8qEbawq1lrjbCn+NZwubjSWVIpW0USMa5zGv2LELFAYntIe57Ku3ekJKw== tnmt@hydrangea (RSA 4096)";
    hydrangea = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICUZO2rriQloQ/mQADud1tIJRpvcyq8NngULwVTsIqm8 tnmt@hydrangea";
    work_mac = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMEbttselTEO+niVdO0fLRoC8qFRslEVtPpFgsGa7xUQ tnmt@work_mac";
    # RSA 4096 primary key for work_mac; work_mac (ed25519) stays as fallback.
    work_mac_rsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCMeOwvh3Dut446ySRO9tkSc6M3YDCvGnHrkgBazNZANq9UsyrNvHpnRl6xI9SV4zi1JJkzHl+nOGUXNl2XvWSDCmKaMvmdsYMZUVUooni5F8a6dc60Tl56EIwR1soH/LYzButbimW5JGFe5t/c7M06j1/+HAgIGVBlj+XtbIRNt3qwtKybLj8U77HePPUUyJ5lRKZExRhoVavG+8xQmqzvQuJcTTbv+k2YnQ5IapAh/xpQjzIbQKNtSMmMAxA4Zd7lFXKP8k/xHAAM+qfDFfxtmXLlwAJ/CyN13JOFKmz3CZAl0RcBi7Uet+lH0Cw2SIYmYuncMD1l8u8ns9WOvFHcTvFSFwpQUk1bE5vkoTYcHy4Zn3SAXgUo1QEv8c2I0z5bfkA/MkZDeRFpOmisYthwBEvoglC+QOAQaKJdonqAKRs+gYfM6KAllGdmhjZmr2qZvhq6DNkp0DkBREWFsl/rl+ut+nYPfezH/4Kl+G74Bqaa7Cft9Xw7Z+O/Cz/s3I+lPWVXfdon5U6kdfrkMAzNgOZN2ECxPezH26znZORi68UCFlUwvW/fNvYFWLIbWof+DQGB5roMMn9kwCNfzpNbXhX16TUByprlKAXLb/a4kQGQN3/oDQq4BhgeDylF3/Yr/AseWD9vrWj19lWv5Dj07/lkoiVOok4PiDwVbq5Pkw== tnmt@work_mac (RSA 4096)";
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
