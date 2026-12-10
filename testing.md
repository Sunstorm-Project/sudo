# Sudo 1.9.17p2 testing

The SVR4 package passed pkgadd and pkgchk in Solaris 7 SPARC QEMU. Installed sudo was root-owned with mode 4755 and sudoers had mode 0440. The hardened package passed relocation checks with libsolcompat 1.0.1. The controlled sudoers policy allowed the named test command, denied an unlisted command, and rejected a noninteractive invocation when a password was required. A successful interactive password entry was outside this test.
