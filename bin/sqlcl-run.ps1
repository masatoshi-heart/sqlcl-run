# SQLcl-run PowerShell Script for Windows
# Oracle SQLcl Non-Interactive Wrapper

param(
    [Parameter(Mandatory=$true)]
    [string]$Profile,

    [Parameter(Mandatory=$false)]
    [string]$Sql,

    [Parameter(Mandatory=$false)]
    [string]$File,

    [Parameter(Mandatory=$false)]
    [string[]]$Bind,

    [Parameter(Mandatory=$false)]
    [ValidateSet('json', 'csv')]
    [string]$Format = 'json',

    [Parameter(Mandatory=$false)]
    [switch]$Commit,

    [Parameter(Mandatory=$false)]
    [switch]$Help
)

function Show-Usage {
    Write-Host @"
Usage: sqlcl-run.ps1 -Profile <name> [-Sql '<stmt>' | -File <path>] [-Bind name:type=value ...] [-Format json|csv] [-Commit]

Parameters:
  -Profile <name>        Connection profile name (required)
  -Sql <statement>       SQL statement to execute
  -File <path>           SQL file to execute
  -Bind <var>            Bind variable (format: name:type=value)
  -Format <format>       Output format: json or csv (default: json)
  -Commit                Commit changes (default: rollback)
  -Help                  Show this help message

Examples:
  sqlcl-run.ps1 -Profile mydb -Sql "SELECT SYSDATE FROM DUAL" -Format json
  sqlcl-run.ps1 -Profile mydb -Sql "SELECT * FROM users WHERE id = :id" -Bind "id:number=123"
  sqlcl-run.ps1 -Profile mydb -File query.sql -Bind "name:string=John" -Format csv
  sqlcl-run.ps1 -Profile mydb -Sql "UPDATE users SET status = :st WHERE id = :id" -Bind "st:string=ACTIVE","id:number=100" -Commit
"@
    exit 0
}

if ($Help) {
    Show-Usage
}

# Validate parameters
if (-not $Sql -and -not $File) {
    Write-Error "Either -Sql or -File parameter is required"
    Show-Usage
}

# Profile file path
$ProfilePath = Join-Path $env:USERPROFILE ".sqlcl-run\profiles\$Profile.env"

if (-not (Test-Path $ProfilePath)) {
    Write-Error "Profile not found: $ProfilePath"
    exit 2
}

# Load profile
$ProfileConfig = @{}
Get-Content $ProfilePath | ForEach-Object {
    if ($_ -match '^\s*([^=]+)\s*=\s*(.+)\s*$') {
        $key = $matches[1].Trim()
        $value = $matches[2].Trim().Trim("'").Trim('"')
        $ProfileConfig[$key] = $value
    }
}

# Build connection command
$Mode = $ProfileConfig['MODE']
if ($Mode -eq 'wallet') {
    $TnsAlias = $ProfileConfig['TNS_ALIAS']
    if (-not $TnsAlias) {
        Write-Error "TNS_ALIAS required for wallet mode"
        exit 2
    }

    if ($ProfileConfig['SQLNET_ORA_DIR']) {
        $env:TNS_ADMIN = $ProfileConfig['SQLNET_ORA_DIR']
    }

    $ConnectCmd = "conn /@$TnsAlias"
}
elseif ($Mode -eq 'userpass') {
    $ConnectUser = $ProfileConfig['CONNECT']
    $ConnectString = $ProfileConfig['CONNECT_STRING']

    if (-not $ConnectUser) {
        Write-Error "CONNECT required for userpass mode"
        exit 2
    }

    # Get password from Windows Credential Manager
    $PasswordCommand = $ProfileConfig['PASSWORD_COMMAND']
    if ($PasswordCommand) {
        # Execute password command
        if ($PasswordCommand -match 'Get-StoredCredential') {
            $Password = Invoke-Expression $PasswordCommand
        } else {
            # For backward compatibility with PASSWORD environment variable
            $Password = Invoke-Expression $PasswordCommand
        }
    }
    elseif ($ProfileConfig['PASSWORD']) {
        $Password = $ProfileConfig['PASSWORD']
    }
    else {
        Write-Error "Password source not provided (PASSWORD_COMMAND or PASSWORD)"
        exit 2
    }

    if ($ConnectString) {
        $ConnectCmd = "conn $ConnectUser/`"$Password`"@$ConnectString"
    } else {
        $ConnectCmd = "conn $ConnectUser/`"$Password`""
    }
}
else {
    Write-Error "Invalid MODE: $Mode"
    exit 2
}

# Create temporary SQL file
$TmpSql = [System.IO.Path]::GetTempFileName() + ".sql"

# Build SQL script
$SqlScript = @"
set echo off verify off feedback off heading on termout on pagesize 50000 linesize 32767 long 1000000 longchunksize 100000 trimout on trimspool on define off serveroutput on size unlimited
set sqlformat $Format
whenever oserror exit 1
whenever sqlerror exit sql.sqlcode rollback
$ConnectCmd
"@

# Add bind variables
if ($Bind) {
    foreach ($BindVar in $Bind) {
        if ($BindVar -match '^([^:=]+):([^:=]+)=(.+)$') {
            $name = $matches[1]
            $type = $matches[2]
            $value = $matches[3]

            switch ($type) {
                'number' {
                    $SqlScript += "`nvariable $name number`n"
                    $SqlScript += "exec :$name := $value`n"
                }
                'string' {
                    # Escape single quotes and use q'[]' syntax
                    $escaped = $value -replace ']', ']]'
                    $SqlScript += "`nvariable $name varchar2(4000)`n"
                    $SqlScript += "exec :$name := q'[$escaped]'`n"
                }
                'date' {
                    $SqlScript += "`nvariable $name date`n"
                    $SqlScript += "exec :$name := to_date('$value','YYYY-MM-DD`"T`"HH24:MI:SS')`n"
                }
                'timestamptz' {
                    $SqlScript += "`nvariable $name timestamp with time zone`n"
                    $SqlScript += "exec :$name := to_timestamp_tz('$value','YYYY-MM-DD`"T`"HH24:MI:SS.FF TZH:TZM')`n"
                }
                default {
                    Write-Error "Unsupported bind type: $type"
                    exit 2
                }
            }
        }
        else {
            Write-Error "Invalid bind variable format: $BindVar (expected: name:type=value)"
            exit 2
        }
    }
}

# Add SQL statement or file
if ($File) {
    $SqlScript += "`n@`"$File`"`n"
}
else {
    # Remove newlines and normalize spaces
    $SqlOneLine = $Sql -replace '\r?\n', ' ' -replace '\s+', ' '
    # Check if SQL ends with semicolon
    if ($SqlOneLine -match ';\s*$') {
        $SqlScript += "`n$SqlOneLine`n"
    } else {
        $SqlScript += "`n$SqlOneLine;`n"
    }
}

# Add commit/rollback
if ($Commit) {
    $SqlScript += "commit`n"
} else {
    $SqlScript += "rollback`n"
}

$SqlScript += "exit`n"

# Write to temporary file
[System.IO.File]::WriteAllText($TmpSql, $SqlScript, [System.Text.Encoding]::UTF8)

# Execute SQLcl
try {
    # Check if sql command exists
    $SqlclCmd = Get-Command sql -ErrorAction SilentlyContinue
    if (-not $SqlclCmd) {
        Write-Error "SQLcl not found. Please ensure 'sql' is in your PATH."
        exit 1
    }

    # Execute with -S (silent mode) using stdin redirect
    $result = Get-Content $TmpSql | & sql -S /nolog 2>&1

    # Output result
    $result | Write-Output

    # Get exit code
    $exitCode = $LASTEXITCODE
}
finally {
    # Cleanup temporary file
    if ($env:DEBUG_SQLCL -eq "1") {
        Copy-Item $TmpSql "$env:TEMP\last-sqlcl-run.sql" -Force
    }
    Remove-Item $TmpSql -ErrorAction SilentlyContinue
}

exit $exitCode
