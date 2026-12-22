# Catalog of SSH public keys for tnmt's machines.
#
# All entries are *public* keys — safe to commit unencrypted. sops
# encryption would add no confidentiality value here and only add friction.
#
# Structure:
#   hosts.<machine>Rsa  — per-machine RSA 4096 key (one private key that
#                         lives only on that machine).
#   mobile.<host><App>  — per-app key on a mobile device. One key per app
#                         because mobile apps sandbox their key storage
#                         (cannot export/share between apps).
#
# How to use:
#   let pubkeys = import ../../modules/common/ssh-pubkeys.nix;
#   in users.users.tnmt.openssh.authorizedKeys.keys = with pubkeys; [
#     hosts.workMacRsa
#     hosts.dahliaRsa
#     mobile.zfold7SshTerm
#   ];
{
  hosts = {
    dahliaRsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCy0X0kBhQpT2aU3bxbNw+WwdyUa9AwPX5av/T1hX0Cb+d+xjbU80xC4vVNh3m4aHcE5Mad7a8fBnrYfAaiJjtRdun6wkAYFvTP8y5E0nyxFNTyw0a1LP3QlLuyNro3izJ2r24Mr807EaBu7i7MNwqKy04Q1VR6upyxQsZNplO1OCI/FEV8/fekuBmyKt0YmvBM3y1pGWGXCHnCwcVtolLMjGfM6BsdgdXhZlGRYwK7Lk7FILog1UfZABLIM2z87BWINoUuM5TTMh3gpJYyFYbtez3iBzJdKTov9YJWgqutHlrrDkSwVWov5q3wl8K3Kxz6OsMDE79RGCcFFBv9vdcDq+GLJPaun5PCQ/Yb+11fGRMS9DlA33YuQhmvmH7hqK14+qna1tOMpsISwtSjZkvWjpZcuzMyC4XthW5tUW+K5U/WWbMFdVq1wV/MAn7XVJXLXBllQFBEoD2el9lndAMUlvcqiKOmEpjEzDZVld91i7t3XGjghgnbjb4arihDRUw4Hu4YjJuU/wNQr2YAAXeiZasAnFPVSjZGUP4IFADNheqqJPWXYmyTeXCyh+R+Mcv3g4CD4HP2KxaE71p+HZxCjnR1tQcUjb1GbK27s06UeTCfZXApiaKQTbJv4koT5reHi3c8+k2xFjL1s9zU2XlwdZz4l2oNHqwUL2fOwm6QWw== tnmt@dahlia (RSA 4096)";
    sunflowerWslRsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCx9IfhKYGLu1a4wKhvyi7t+pnfhdkvCP0nC3AEsnCKIa6QTBS+0OpcYeOphGuSfpVmGwddc4S6SwDYl+v4qVZjUO1GmNeXg1xJ1qtDdlcrohwJgLdPqCP+b/lmHbVNP8ZtIOXMorE6wuT7E7RYNbMkAI6ocruMeHOX2FxmteeeLLhyHg5zsm2JA8/gr0K9WVSw2jwVTQrFA6Pg3IgQb3VEvyx1rfqquv00iXA8dxVkj4XCQR55UaZEumO8/MgIXxe1tqp0DncJ1//AlA09poEnp/ScHZWJXC8dyQdi6HgN5gnPWDPBrHMVNGCdGLqE3GZ06uLALB306uvVUUIHdzDvdn5vNn37AWi8cMxx98E4Hha6gJWkB4KR9sGppAEHYy+8vV7vQ7CDjntK1C3njwI0iRpqTyFo1Vg4m1a5YYiLBSOnk5hqn3bKFJpieYiADmVaB6gc2yR/v6FyFapM73sqeaBz/0uBBh4j3BNLxh6zLKACCCfu679OhVtCfJi8ndarXN5fW7pBJub+WT3JQ9PZxC5Xllp7h5S/nrEBg1TdBf/3LtsaOpzggvmmqurE/myeROOJed60iesqZEggxICryDDuSyAD1qsoeakPYG44fv/9Em/6oiNW7NCbRekSImrTcgVgES2c+7axNhIjWJFHpoUgOV4iiO9fyse7JkQK7w== tnmt@sunflower-wsl (RSA 4096)";
    hydrangeaRsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDITOB1Pm13zIOnhUoavAsm6GSalibSFyqnVEK+1qJH4qIYyNMkZzk/TjT3MjegB3eoh00HaQZIGGz02TmpfNEfZTeeNR3A7ox4bLa9tvgcjW4Oed8g/Ifsl/oQlhrcxG2tQNptpBrVZgx3/wCS4WyJqXO3CoEN+cFI2ihG0gumirjFj1QD/BjaF4FV2bcQ8CTmo1LZ6xaZlmL5u6UoHDASEr7KcDjdwC04wviunqBsaMpqlFCyLjIy0qK2c4H7Er7cwLtT5VBdHjuq/K0Za/jaoJPqgwUETR55qX/atZuxjD9QkbOcIxSP7kna77VDn6hhrs2v9VUOWb/cFPD5pd46JPh7qQ3O83+gtRFF0ybxGDJrayb0e0RmMZHXcxfCdM/AR4l73lYY+hXzFEvQ1EqXQeIr4jGmfceg8K0TsHFbxkQZAJ6q5jZKPgMJbQYkTQJ7xf7WLUOl02HkNOksM3Effcjo6WVL1/KBGmUyf2ubzSdERJix0HGt4U34DoFSo3tecawiT/tHWjtfqD686QC80vWa7KN2DnbYSVWtxdnvkikkZXaTnrmnky9TSEkumixGhWcS3RAO0CTogtDDxERaEMSppr4hg4gO8AQ3h+YO6xvg65lE/8qEbawq1lrjbCn+NZwubjSWVIpW0USMa5zGv2LELFAYntIe57Ku3ekJKw== tnmt@hydrangea (RSA 4096)";
    workMacRsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCMeOwvh3Dut446ySRO9tkSc6M3YDCvGnHrkgBazNZANq9UsyrNvHpnRl6xI9SV4zi1JJkzHl+nOGUXNl2XvWSDCmKaMvmdsYMZUVUooni5F8a6dc60Tl56EIwR1soH/LYzButbimW5JGFe5t/c7M06j1/+HAgIGVBlj+XtbIRNt3qwtKybLj8U77HePPUUyJ5lRKZExRhoVavG+8xQmqzvQuJcTTbv+k2YnQ5IapAh/xpQjzIbQKNtSMmMAxA4Zd7lFXKP8k/xHAAM+qfDFfxtmXLlwAJ/CyN13JOFKmz3CZAl0RcBi7Uet+lH0Cw2SIYmYuncMD1l8u8ns9WOvFHcTvFSFwpQUk1bE5vkoTYcHy4Zn3SAXgUo1QEv8c2I0z5bfkA/MkZDeRFpOmisYthwBEvoglC+QOAQaKJdonqAKRs+gYfM6KAllGdmhjZmr2qZvhq6DNkp0DkBREWFsl/rl+ut+nYPfezH/4Kl+G74Bqaa7Cft9Xw7Z+O/Cz/s3I+lPWVXfdon5U6kdfrkMAzNgOZN2ECxPezH26znZORi68UCFlUwvW/fNvYFWLIbWof+DQGB5roMMn9kwCNfzpNbXhX16TUByprlKAXLb/a4kQGQN3/oDQq4BhgeDylF3/Yr/AseWD9vrWj19lWv5Dj07/lkoiVOok4PiDwVbq5Pkw== tnmt@work_mac (RSA 4096)";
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
