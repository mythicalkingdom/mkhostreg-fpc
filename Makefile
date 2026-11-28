# SPDX-License-Identifier: GPL-3.0-or-later
FPC = fpc -Mobjfpc -Sh -vewn -Fusrc -FUbuild -FEbuild
.PHONY: all test clean
all: build/hostregtest
build/hostregtest: src/HostReg.pas tests/hostregtest.pas
	@mkdir -p build
	$(FPC) tests/hostregtest.pas
test: all
	./build/hostregtest
clean:
	rm -rf build
