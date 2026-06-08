# Changelog

All notable changes to mri2print will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.1.0] - 2026-01-16

### Added
- FreeSurfer 7.4.1 is now bundled directly in the Apptainer container
- FSL is now bundled directly in the Apptainer container
- FreeSurfer license validation with helpful error messages

### Changed
- Container is now self-contained (no external FreeSurfer/FSL installation required)
- Only bind-mount required: FreeSurfer license file (`-B license.txt:/opt/freesurfer/license.txt`)
- Reduced container size by removing unnecessary FreeSurfer/FSL components
- Updated documentation to reflect self-contained container approach

### Removed
- Requirement to bind-mount FreeSurfer and FSL installations at runtime

## [2.0.0] - 2025-01-15

### Added
- Complete CLI interface with help, versioning, and comprehensive options
- Apptainer/Singularity container for reproducible execution
- Verbosity control (quiet to debug output)
- File logging with `--log-file` option
- Modular processing with `--skip-cortex` and `--skip-subcortex` options
- Automatic gzip compression of output files
- Customizable Taubin smoothing parameters via CLI:
  - `--cortex-lambda`, `--cortex-mu`, `--cortex-iterations`
  - `--subcortex-lambda`, `--subcortex-mu`, `--subcortex-iterations`
- Provenance logging (`sub-<id>_provenance.log`) with command line and parameters
- Version bump script (`bin/version-bump`) for semantic versioning
- pymeshlab integration for headless mesh processing (replaces meshlabserver)
- FreeSurfer and FSL bind-mount support for container execution (superseded in v2.1.0)

### Changed
- Replaced meshlabserver with pymeshlab for headless operation
- FreeSurfer and FSL were bind-mounted at runtime (changed to embedded in v2.1.0)
- Improved error handling and logging throughout

### Fixed
- STL file combining now works correctly (ASCII format for sed-based merging)
- FreeSurfer setup script sourcing no longer causes silent exits
- Python shebang uses `/usr/bin/python3` to avoid FSL's Python

## [1.0.0] - Initial Release

### Added
- Basic FreeSurfer to STL conversion functionality
- Cortical surface processing (left and right hemispheres)
- Subcortical structure extraction and tessellation
- Taubin smoothing filters
- Mesh decimation support
