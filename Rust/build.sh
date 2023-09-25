#!/bin/sh

#
# This script will build the required rust language binding files (needed for C2PA signing) and create a framework out of them.
#

rustup target add aarch64-apple-ios
rustup target add x86_64-apple-ios
rustup target add aarch64-apple-ios-sim

HEADERPATH="bindings/c2pa_signFFI.h"
TARGETDIR="target"
OUTDIR="../Proofmode/C2PA"
RELDIR="release"
NAME="c2pa_sign"
STATIC_LIB_NAME="lib${NAME}.a"
NEW_HEADER_DIR="bindings/include"

cargo build --target aarch64-apple-ios --release
cargo build --target x86_64-apple-ios --release
cargo build --target aarch64-apple-ios-sim --release

mkdir -p "${NEW_HEADER_DIR}"
cp "${HEADERPATH}" "${NEW_HEADER_DIR}/"
cp "bindings/c2pa_signFFI.modulemap" "${NEW_HEADER_DIR}/module.modulemap"

rm -rf "${OUTDIR}/${NAME}_framework.xcframework"

xcrun lipo -create -output "${TARGETDIR}/simulators.a" "${TARGETDIR}/aarch64-apple-ios-sim/${RELDIR}/${STATIC_LIB_NAME}" "${TARGETDIR}/x86_64-apple-ios/${RELDIR}/${STATIC_LIB_NAME}"

xcodebuild -create-xcframework \
	   -library "${TARGETDIR}/aarch64-apple-ios/${RELDIR}/${STATIC_LIB_NAME}" \
	   -headers "${NEW_HEADER_DIR}" \
	   -library "${TARGETDIR}/simulators.a" \
	   -headers "${NEW_HEADER_DIR}" \
    -output "${OUTDIR}/${NAME}_framework.xcframework"

cp "bindings/${NAME}.swift" "${OUTDIR}/"
