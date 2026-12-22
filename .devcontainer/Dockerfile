FROM mcr.microsoft.com/devcontainers/java:3-17-bookworm

# The base image can ship an apt source for Yarn whose signing key has expired.
# While it is there, every "apt-get update" fails (devcontainer features and our setup script).
RUN grep -rl "yarnpkg" /etc/apt/sources.list.d/ 2>/dev/null | xargs -r rm -f
