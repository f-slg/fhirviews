#!/usr/bin/env bash
set -euo pipefail
image="ghcr.io/r-hub/containers/clang23"
docker pull "$image"
docker image inspect -f 'IMAGE_ID={{.Id}} REPO_DIGESTS={{json .RepoDigests}}' "$image"
cid=""
cleanup() { if [[ -n "$cid" ]]; then docker rm -f --volumes "$cid" >/dev/null 2>&1 || true; fi; }
trap cleanup EXIT
cid="$(docker run -d --network bridge --entrypoint sleep -v "$PWD:/src:ro" "$image" infinity)"
docker exec "$cid" bash -lc 'cat /etc/os-release; uname -m; R --version; R CMD config CXX; R CMD config CXX17; clang++ --version || clang++-23 --version'
# R-hub official experimental ABI-matched package repository; explicit exact DuckDB binary.
docker exec "$cid" bash -lc 'mkdir -p /tmp/qa-lib /tmp/qa-work /tmp/qa-home; cp -a /src/. /tmp/qa-work/; rm -rf /tmp/qa-work/.git'
docker exec -e R_LIBS_USER=/tmp/qa-lib "$cid" Rscript --vanilla -e 'stopifnot(requireNamespace("pak",quietly=TRUE)); options(repos=c(RHUB="https://raw.githubusercontent.com/r-hub/repos/main/ubuntu-26.04/4.7/libc++",CRAN="https://cloud.r-project.org")); pak::pkg_install(c("cli","httr2","jsonlite","rlang","V8","DBI","dbplyr","dplyr","httpuv","jose","knitr","openssl","rmarkdown","rstudioapi","RSQLite","testthat","pkgload"),lib="/tmp/qa-lib",ask=FALSE)'
docker exec "$cid" bash -lc 'curl -fL --retry 1 --max-time 120 "https://github.com/cran/duckdb/releases/download/2.0.1/duckdb_2.0.1_b3_R4.7_x86_64-pc-linux-gnu-ubuntu-26.04-libc++.tar.gz" -o /tmp/duckdb_2.0.1.tar.gz && echo "dcc579ff4986a3787b1275fed488253fa02cd881379011195215da3dacd5804f  /tmp/duckdb_2.0.1.tar.gz" | sha256sum --check'
docker exec -e R_LIBS_USER=/tmp/qa-lib "$cid" R CMD INSTALL -l /tmp/qa-lib /tmp/duckdb_2.0.1.tar.gz
docker exec -e R_LIBS_USER=/tmp/qa-lib "$cid" bash -lc 'set -euo pipefail; so="$(Rscript --vanilla -e '\''stopifnot(as.character(packageVersion("duckdb"))=="2.0.1"); cat(system.file("libs","duckdb.so",package="duckdb"))'\'')"; [[ -s "$so" ]]; ldd "$so"; ldd "$so" | grep -F "libc++.so"'
# Test container disconnected BEFORE any extension command, fixture or check.
docker network disconnect bridge "$cid"
[[ "$(docker inspect -f '{{len .NetworkSettings.Networks}}' "$cid")" == 0 ]]
echo "QA_NETWORK,no_attached_container_network"
uid="$(id -u)"; gid="$(id -g)"
docker exec "$cid" chown -R "$uid:$gid" /tmp/qa-work /tmp/qa-home /tmp/qa-lib
docker exec --user "$uid:$gid" -e HOME=/tmp/qa-home -e R_LIBS_USER=/tmp/qa-lib -e LANG=C.UTF-8 -e LC_ALL=C.UTF-8 -w /tmp/qa-work "$cid" bash data-raw/qa-cran060-clang-test.sh
