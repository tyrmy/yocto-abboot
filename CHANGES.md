# Changes: Intel Core i7 Machine Configuration

## Summary

Updated the project to use the official `intel-corei7-64` machine configuration from the `meta-intel` layer instead of a custom machine configuration.

## Changes Made

### 1. Build Setup (`build-setup.sh`)
- Added `meta-intel` repository to the setup script
- Updated `MACHINE` setting from `"abboot-x86-64"` to `"intel-corei7-64"`
- Added `meta-intel` layer to `BBLAYERS` configuration
- Updated output path references to use `intel-corei7-64`

### 2. Machine Configuration
- **Removed**: `meta-abboot/conf/machine/abboot-x86-64.conf`
- **Added**: `meta-abboot/conf/machine/intel-corei7-64.conf`
  - Uses `require conf/machine/intel-corei7-64.conf` to inherit base configuration
  - Adds A/B boot specific settings on top of the Intel machine config

### 3. Layer Dependencies
- Updated `meta-abboot/conf/layer.conf` to include dependency on `intel` layer

### 4. Documentation Updates
- **README.md**: Updated all references from "x86-64" to "Intel Core i7 64-bit"
- **TESTING.md**: Updated image paths and QEMU commands
- **ARCHITECTURE.md**: Updated system description
- Updated file paths in customization examples

### 5. WKS File
- Updated comments to reflect Intel Core i7 target

## Benefits

1. **Official Support**: Uses the well-maintained `intel-corei7-64` machine from meta-intel
2. **Better Hardware Support**: Inherits all Intel-specific optimizations and drivers
3. **Upstream Compatibility**: Follows Yocto best practices by reusing existing machine configs
4. **Maintenance**: Reduces custom code maintenance burden

## Build Commands

The build process remains the same:

```bash
./build-setup.sh
cd build
bitbake abboot-image
```

The output image will now be located at:
```
tmp/deploy/images/intel-corei7-64/abboot-image-intel-corei7-64.wic
```

## Compatibility

This change maintains full compatibility with the A/B boot functionality while providing better Intel hardware support through the official meta-intel layer.
