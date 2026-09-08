#!/usr/bin/env bash
# =============================================================================
# mri2print - Utility Functions Library
# =============================================================================
# This file contains shared utility functions for the mri2print pipeline.
# Source this file in your scripts: source "$(dirname "$0")/../lib/utils.sh"
# =============================================================================

# -----------------------------------------------------------------------------
# Color definitions (disabled if not a terminal or NO_COLOR is set)
# -----------------------------------------------------------------------------
if [[ -t 1 ]] && [[ -z "${NO_COLOR:-}" ]]; then
    readonly RED=$'\033[0;31m'
    readonly GREEN=$'\033[0;32m'
    readonly YELLOW=$'\033[0;33m'
    readonly BLUE=$'\033[0;34m'
    readonly MAGENTA=$'\033[0;35m'
    readonly CYAN=$'\033[0;36m'
    readonly BOLD=$'\033[1m'
    readonly RESET=$'\033[0m'
else
    readonly RED=''
    readonly GREEN=''
    readonly YELLOW=''
    readonly BLUE=''
    readonly MAGENTA=''
    readonly CYAN=''
    readonly BOLD=''
    readonly RESET=''
fi

# -----------------------------------------------------------------------------
# Logging configuration
# -----------------------------------------------------------------------------
VERBOSITY=${VERBOSITY:-1}  # 0=quiet, 1=normal, 2=verbose, 3=debug
LOG_FILE=""

# -----------------------------------------------------------------------------
# Logging functions
# -----------------------------------------------------------------------------

# Internal logging function
_log() {
    local level="$1"
    local color="$2"
    local message="$3"
    local min_verbosity="$4"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Console output (respects verbosity)
    if [[ ${VERBOSITY} -ge ${min_verbosity} ]]; then
        echo -e "${color}[${level}]${RESET} ${message}" >&2
    fi
    
    # File output (always logs if LOG_FILE is set)
    if [[ -n "${LOG_FILE}" ]]; then
        echo "[${timestamp}] [${level}] ${message}" >> "${LOG_FILE}"
    fi
}

log_debug() {
    _log "DEBUG" "${MAGENTA}" "$1" 3
}

log_info() {
    _log "INFO" "${BLUE}" "$1" 1
}

log_success() {
    _log "OK" "${GREEN}" "$1" 1
}

log_warn() {
    _log "WARN" "${YELLOW}" "$1" 1
}

log_error() {
    _log "ERROR" "${RED}" "$1" 0
}

log_step() {
    local step_num="$1"
    local total_steps="$2"
    local message="$3"
    _log "STEP ${step_num}/${total_steps}" "${CYAN}" "${message}" 1
}

# -----------------------------------------------------------------------------
# Error handling
# -----------------------------------------------------------------------------

die() {
    log_error "$1"
    exit "${2:-1}"
}

# -----------------------------------------------------------------------------
# File and directory utilities
# -----------------------------------------------------------------------------

require_file() {
    local file="$1"
    local description="${2:-File}"
    if [[ ! -f "${file}" ]]; then
        die "${description} not found: ${file}"
    fi
    log_debug "Found ${description}: ${file}"
}

require_dir() {
    local dir="$1"
    local description="${2:-Directory}"
    if [[ ! -d "${dir}" ]]; then
        die "${description} not found: ${dir}"
    fi
    log_debug "Found ${description}: ${dir}"
}

require_command() {
    local cmd="$1"
    local description="${2:-Command}"
    if ! command -v "${cmd}" &> /dev/null; then
        die "${description} '${cmd}' not found in PATH"
    fi
    log_debug "Found ${description}: $(command -v "${cmd}")"
}

require_executable() {
    local exe="$1"
    local description="${2:-Executable}"
    if [[ ! -x "${exe}" ]]; then
        if [[ ! -f "${exe}" ]]; then
            die "${description} not found: ${exe}"
        else
            die "${description} is not executable: ${exe}"
        fi
    fi
    log_debug "Found ${description}: ${exe}"
}

ensure_dir() {
    local dir="$1"
    if [[ ! -d "${dir}" ]]; then
        log_debug "Creating directory: ${dir}"
        mkdir -p "${dir}" || die "Failed to create directory: ${dir}"
    fi
}

clean_dir() {
    local dir="$1"
    if [[ -d "${dir}" ]]; then
        log_debug "Cleaning directory: ${dir}"
        rm -rf "${dir}" || die "Failed to clean directory: ${dir}"
    fi
    mkdir -p "${dir}" || die "Failed to create directory: ${dir}"
}

# -----------------------------------------------------------------------------
# Command execution utilities
# -----------------------------------------------------------------------------

run_cmd() {
    local description="$1"
    shift
    local cmd=("$@")
    local output=""
    local exit_code=0
    
    log_debug "Running: ${cmd[*]}"

    # This function is used in scripts with `set -e`; temporarily disable
    # errexit so we can handle failures ourselves and print useful diagnostics.
    set +e
    if [[ ${VERBOSITY} -ge 3 ]]; then
        "${cmd[@]}"
        exit_code=$?
    else
        output=$("${cmd[@]}" 2>&1)
        exit_code=$?
    fi
    set -e

    if [[ ${exit_code} -ne 0 ]]; then
        if [[ ${VERBOSITY} -lt 3 ]] && [[ -n "${output}" ]]; then
            log_error "Command output: ${output}"
        fi
        die "${description} failed with exit code ${exit_code}: ${cmd[*]}" ${exit_code}
    fi
    
    log_debug "${description} completed successfully"
    return 0
}

# Run command and capture output
run_cmd_capture() {
    local description="$1"
    shift
    local cmd=("$@")
    local output=""
    local exit_code=0
    
    log_debug "Running: ${cmd[*]}"

    # Prevent `set -e` from aborting before we can capture and report output.
    set +e
    output=$("${cmd[@]}" 2>&1)
    exit_code=$?
    set -e
    
    if [[ ${exit_code} -ne 0 ]]; then
        log_error "Command output: ${output}"
        die "${description} failed with exit code ${exit_code}" ${exit_code}
    fi
    
    echo "${output}"
    return 0
}

# -----------------------------------------------------------------------------
# Progress utilities
# -----------------------------------------------------------------------------

spinner() {
    local pid=$1
    local message="${2:-Processing}"
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0
    
    if [[ ${VERBOSITY} -lt 1 ]] || [[ ! -t 1 ]]; then
        wait "${pid}"
        return $?
    fi
    
    while kill -0 "${pid}" 2>/dev/null; do
        printf "\r${CYAN}[%s]${RESET} %s" "${spin:i++%${#spin}:1}" "${message}"
        sleep 0.1
    done
    
    wait "${pid}"
    local exit_code=$?
    printf "\r\033[K"  # Clear line
    return ${exit_code}
}

# -----------------------------------------------------------------------------
# Filter file utilities
# -----------------------------------------------------------------------------

# Create a custom Taubin smoothing MLX filter file
# Usage: create_taubin_filter <output_file> <lambda> <mu> <iterations>
create_taubin_filter() {
    local output_file="$1"
    local lambda="$2"
    local mu="$3"
    local iterations="$4"

    cat > "${output_file}" << EOF
<!DOCTYPE FilterScript>
<FilterScript>
 <filter name="Taubin Smooth">
  <Param name="lambda" type="RichFloat" value="${lambda}" description="Lambda"/>
  <Param name="mu" type="RichFloat" value="${mu}" description="mu"/>
  <Param name="stepSmoothNum" type="RichInt" value="${iterations}" description="Smoothing steps"/>
  <Param name="Selected" type="RichBool" value="false" description="Affect only selected faces"/>
 </filter>
</FilterScript>
EOF
    log_debug "Created custom Taubin filter: lambda=${lambda}, mu=${mu}, iterations=${iterations}"
}

# -----------------------------------------------------------------------------
# STL utilities
# -----------------------------------------------------------------------------

# Combine multiple STL files into one
combine_stl_files() {
    local output_file="$1"
    shift
    local input_files=("$@")
    local solid_name
    solid_name=$(basename "${output_file}" .stl)
    
    log_debug "Combining ${#input_files[@]} STL files into ${output_file}"
    
    echo "solid ${solid_name}" > "${output_file}"
    for input in "${input_files[@]}"; do
        if [[ -f "${input}" ]]; then
            # Remove solid/endsolid lines and append content
            sed -e '/^solid/d' -e '/^endsolid/d' "${input}" >> "${output_file}"
        else
            log_warn "STL file not found, skipping: ${input}"
        fi
    done
    echo "endsolid ${solid_name}" >> "${output_file}"
    
    log_debug "Combined STL written to ${output_file}"
}

# -----------------------------------------------------------------------------
# Provenance log utilities
# -----------------------------------------------------------------------------

# Write a provenance log file with command line and parameters
# Usage: write_provenance_log <output_file> <cmd_line> <version> <subject_id> <freesurfer_dir> <output_dir> [extra_params...]
write_provenance_log() {
    local output_file="$1"
    local cmd_line="$2"
    local version="$3"
    local subject_id="$4"
    local freesurfer_dir="$5"
    local output_dir="$6"
    shift 6
    local extra_params=("$@")

    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S %Z')
    local hostname
    hostname=$(hostname 2>/dev/null || echo "unknown")
    local user
    user=$(whoami 2>/dev/null || echo "unknown")

    cat > "${output_file}" << EOF
# mri2print Provenance Log
# Generated: ${timestamp}

## Command Line
${cmd_line}

## Environment
- Version: ${version}
- Timestamp: ${timestamp}
- Host: ${hostname}
- User: ${user}

## Input/Output
- Subject ID: ${subject_id}
- FreeSurfer directory: ${freesurfer_dir}
- Output directory: ${output_dir}

## Parameters
EOF

    # Append extra parameters
    for param in "${extra_params[@]}"; do
        echo "- ${param}" >> "${output_file}"
    done

    log_debug "Wrote provenance log to ${output_file}"
}

# -----------------------------------------------------------------------------
# Validation utilities
# -----------------------------------------------------------------------------

validate_subject_id() {
    local subject="$1"
    if [[ -z "${subject}" ]]; then
        die "Subject ID is required"
    fi
    # Remove 'sub-' prefix if present for consistency
    echo "${subject#sub-}"
}

# -----------------------------------------------------------------------------
# Environment setup
# -----------------------------------------------------------------------------

setup_freesurfer() {
    # setup_freesurfer [fs_home] [fs_shim]
    local fs_home="${1:-${FREESURFER_HOME:-/opt/freesurfer}}"
    local fs_shim="${2:-${FREESURFER_SHIM:-}}"

    if [[ -d "${fs_home}" ]]; then
        export FREESURFER_HOME="${fs_home}"
        export SUBJECTS_DIR="${fs_home}/subjects"
        export PATH="${fs_home}/bin:$PATH"

        # Try to source SetUpFreeSurfer.sh but don't fail if it has issues
        local setup_script="${fs_home}/SetUpFreeSurfer.sh"
        if [[ -f "${setup_script}" ]]; then
            # shellcheck source=/dev/null
            # Use subshell to isolate any errors from the setup script
            (source "${setup_script}") &> /dev/null || true
            log_debug "FreeSurfer environment initialized from ${fs_home}"
        else
            log_debug "FreeSurfer setup script not found, using minimal environment"
        fi
        return 0
    fi

    # If FreeSurfer is not installed natively, try to use a shim that will
    # invoke FreeSurfer commands (for example, using a SIF via apptainer).
    if [[ -n "${fs_shim}" ]] && [[ -x "${fs_shim}" ]]; then
        local shim_dir
        shim_dir=$(mktemp -d -t mri2print-fs-shim-XXXX) || die "Failed to create shim directory"

        # Create small wrappers for commonly used FreeSurfer commands
        for cmd in mri_convert mri_binarize mri_pretess mri_tessellate mris_convert; do
            cat > "${shim_dir}/${cmd}" <<-SH
#!/usr/bin/env bash
exec "${fs_shim}" ${cmd} "$@"
SH
            chmod +x "${shim_dir}/${cmd}"
        done

        # Prepend shim dir to PATH so require_command can find these commands
        export PATH="${shim_dir}:$PATH"
        log_debug "FreeSurfer shim initialized (commands proxied via ${fs_shim})"
        return 0
    fi

    die "FreeSurfer home not found: ${fs_home}. Provide a native installation or a freesurfer shim and set FREESURFER_SHIM or pass --freesurfer-shim to the CLI."
}
