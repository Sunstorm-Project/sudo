PKG_CODE="SSTsudo"
VERSION="1.9.17p2"
URL="https://www.sudo.ws/dist/sudo-1.9.17p2.tar.gz"
SHA256="4a38a1ab3adb1199257edc2a7c4a2bd714665eb605b04368843b06dada2cfcfb"

build_sudo() {
    banner "Building: sudo ${VERSION}"
    local dest="${STAGING}/sudo"
    rm -rf "$dest" "${WORK}/sudo-${VERSION}"

    download "${URL}" "${SOURCES}/sudo-${VERSION}.tar.gz"
    verify_sha256 "${SOURCES}/sudo-${VERSION}.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/sudo-${VERSION}.tar.gz"

    # Custom build — sudo's configure uses recursive make and bakes
    # LIBS into every sub-directory Makefile via @LIBS@.  Passing LIBS=""
    # to configure and overriding at make time doesn't propagate to
    # sub-makes (lib/util, plugins/sudoers, etc.), causing link failures.
    # Put -l flags in LDFLAGS instead — sudo's configure handles them fine
    # there since it uses $CC $CFLAGS $LDFLAGS for its link tests.

    # Gut sudo's compat/getaddrinfo.h — it redefines struct addrinfo, EAI_*,
    # AI_* with values that conflict with our libsolcompat network.h.
    # libsolcompat already provides all of these for Solaris 7.
    log "  Removing sudo compat/getaddrinfo.h (provided by libsolcompat)..."
    echo "/* emptied — getaddrinfo provided by libsolcompat */" \
        > "${WORK}/sudo-${VERSION}/include/compat/getaddrinfo.h"

    local build_dir="${WORK}/sudo-build"
    rm -rf "${build_dir}"
    mkdir -p "${build_dir}"
    cd "${build_dir}"

    # Load shared SST cross-compile cache (provides ac_cv_func_getaddrinfo
    # and friends so sudo's gnulib-derived probes don't trip on missing
    # runtime tests).
    source_sst_cache

    # Solaris 7 uses libsolcompat for the GCC stack-protector runtime.
    local stack_protector_specs="${PACKAGES_DIR}/sudo/stack-protector.specs"
    log "  Configuring sudo..."
    "${WORK}/sudo-${VERSION}/configure" \
        --host="${TARGET}" \
        --build="${BUILD}" \
        --prefix="${PREFIX}" \
        --with-sysroot="${SYSROOT}" \
        --sysconfdir=/opt/sst/etc \
        --with-rundir=/var/run/sudo \
        --without-pam \
        CC="${CC}" \
        CXX="${CXX}" \
        AR="${AR}" \
        AS="${AS}" \
        LD="${LD}" \
        RANLIB="${RANLIB}" \
        STRIP="${STRIP}" \
        NM="${NM}" \
        CPPFLAGS="${COMMON_CPPFLAGS} -D_PATH_VI=\\\"/usr/bin/vi\\\"" \
        CFLAGS="${COMMON_CFLAGS}" \
        CXXFLAGS="${COMMON_CFLAGS}" \
        LDFLAGS="${COMMON_LDFLAGS} -specs=${stack_protector_specs} ${COMMON_LIBS}" \
        > "${LOGS}/sudo-configure.log" 2>&1 \
    || {
        log "  Configure FAILED. Last 50 lines:"
        tail -50 "${LOGS}/sudo-configure.log"
        return 1
    }

    log "  Building sudo..."
    logged_make "${LOGS}/sudo-make.log" -j"${NPROC}"

    log "  Installing sudo to staging..."
    logged_make "${LOGS}/sudo-install.log" install DESTDIR="${dest}"

    pkg_staging "${PKG_CODE}" "${VERSION}" "${dest}" "${PACKAGES_DIR}/sudo"
}
