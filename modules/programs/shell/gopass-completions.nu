# Native gopass completions for Nushell >= 0.117.
# Command signatures: gopass 1.18.1 --help.
#
# use gopass-completions.nu *
# Optional session snapshot: gopass-completions refresh
# To resume live lookup:      gopass-completions clear
#
# Completion only lists names. It never runs show, decrypts an entry,
# reads a password field, or stores a snapshot on disk.

def list-entries [] {
    let result = (^gopass list --flat --json | complete)
    if $result.exit_code != 0 { return null }
    try { $result.stdout | from json | default [] } catch { null }
}

def list-folders [] {
    let result = (^gopass list --folders --json | complete)
    if $result.exit_code != 0 { return null }
    try { $result.stdout | from json | default [] } catch { null }
}

# A record is kept in Nu's environment, not exported as a string to child
# processes. Refresh is opt-in so importing this module never scans a store.
export def --env "gopass-completions refresh" [] {
    let entries = (list-entries)
    let folders = (list-folders)
    if $entries == null or $folders == null {
        error make {msg: "Could not list the gopass store"}
    }
    $env.GOPASS_COMPLETION_CACHE = {entries: $entries, folders: $folders}
}

export def --env "gopass-completions clear" [] {
    hide-env --ignore-errors GOPASS_COMPLETION_CACHE
}

def entries [] {
    if $env.GOPASS_COMPLETION_CACHE? != null {
        $env.GOPASS_COMPLETION_CACHE.entries
    } else {
        list-entries | default []
    }
}

def folders [] {
    if $env.GOPASS_COMPLETION_CACHE? != null {
        $env.GOPASS_COMPLETION_CACHE.folders
    } else {
        list-folders | default []
    }
}

# Quote only names that could be interpreted as Nu expressions or multiple
# words. Match the human-readable name, not the inserted quoted form.
def path-suggestions [paths: list<string>] {
    {
        options: {filter: true, cache: false}
        completions: ($paths | each {|name|
            let value = if $name =~ '^[a-zA-Z0-9_./@%+=:-]+$' and not ($name starts-with '-') {
                $name
            } else {
                $name | to json --raw
            }
            {value: $value, display_override: $name}
        })
    }
}

def complete-entries [] {
    path-suggestions (entries)
}

def complete-folders [] {
    path-suggestions (folders)
}

def complete-paths [] {
    path-suggestions ((folders) ++ (entries) | uniq)
}

def complete-none [] { [] }

# Mount names are distinct from individual secrets. The config command can
# list configured mount names without accessing secret contents.
def complete-stores [] {
    let result = (^gopass config | complete)
    if $result.exit_code != 0 { return [] }
    let names = ($result.stdout | lines
        | parse -r '^mounts\.(?P<name>.+)\.path\s*='
        | get name)
    path-suggestions $names
}

def complete-config-keys [] {
    let result = (^gopass config | complete)
    if $result.exit_code != 0 { return [] }
    $result.stdout | lines | parse -r '^(?P<name>[^=]+?)\s*=.*$' | get name
}

def complete-crypto [] { [age gpgcli openpgp plain] }
def complete-storage [] { [cryptfs fossilfs fs gitfs gogit jjfs] }
def complete-generators [] { [cryptic memorable xkcd external] }
def complete-languages [] { [en de] }
def complete-audit-formats [] { [text csv html json] }
def complete-passkey-algorithms [] { [ES256 EdDSA RS256] }
def complete-user-verification [] { [required preferred discouraged] }

# Command-wide completion in Nu 0.117 does not reliably apply the native
# argument filter. Filter names before building suggestion records.
def matching-entries [token: record] {
    let raw = $token.text
    let query = if ($raw starts-with '"') or ($raw starts-with "'") or ($raw starts-with "`") {
        $raw | str substring 1..
    } else {
        $raw
    }
    let escaped = ($query | str escape-regex)
    let pattern = match ($env.config.completions.algorithm? | default "prefix") {
        fuzzy => ($query | split chars | each { str escape-regex } | str join ".*")
        substring => $escaped
        _ => $"^($escaped)"
    }
    let pattern = if ($env.config.completions.case_sensitive? | default false) {
        $pattern
    } else {
        "(?i)" + $pattern
    }
    path-suggestions (entries | where {|name| $name =~ $pattern})
}

# --clip accepts both a bare flag and an optional =N value. Declaring it
# in an extern as bool or string would reject one of these valid forms.
# Instead, advertise it with a command-wide completer; leave the argument
# undeclared so Nu forwards it verbatim.
def complete-display [token: record, place: record] {
    if $place.kind == "flag-name" {
        [
            {value: --clip, description: "Copy password; optional =N line index"}
            {value: -c, description: "Copy password; optional =N line index"}
            {value: -f, description: "Alias for --unsafe"}
            {value: --help, description: "Show command help"}
        ] | where {|flag| $flag.value starts-with $token.text }
    } else if $place.kind == "flag-value" {
        []
    } else {
        # Undeclared flags count as positionals to Nu. Track real arguments
        # so both "show -c <TAB>" and "show --clip=2 <TAB>" list entries.
        let words = ($place.command | skip 1 | drop 1)
        let state = ($words | reduce --fold {args: [], skip_next: false, literal: false} {|word, state|
            if $state.skip_next {
                $state | update skip_next false
            } else if $state.literal {
                $state | update args {|r| $r.args | append $word}
            } else if $word == "--" {
                $state | update literal true
            } else if $word in [--revision -r --chars] {
                $state | update skip_next true
            } else if $word starts-with "-" {
                $state
            } else {
                $state | update args {|r| $r.args | append $word}
            }
        })
        if ($state.args | is-empty) or ($place.command.0 == "gopass" and $state.args == [show]) {
            matching-entries $token
        } else {
            []
        }
    }
}

# Show an entry directly, or dispatch a subcommand.
@complete complete-display
export extern gopass [
    ...args: string
    --renew-expired # Prompt to renew an expired entry
    --yes(-y) # Always answer yes to yes/no questions
    --alsoclip(-C) # Copy the password and show everything
    --qr # Print the password as a QR Code
    --qrbody # Print the body as a QR Code
    --unsafe(-u) # Display secret content despite safecontent
    --safe(-s) # Do not display unsafe content (e.g. the password) even if safecontent is disabled
    --password(-o) # Display only the password. Takes precedence over all other flags.
    --revision(-r): string # Show exact revision or -N for the Nth oldest revision
    --noparsing(-n) # Do not parse the output.
    --nofuzzysearch # Do not start fuzzy search when an entry is not found
    --nosync # Disable auto-sync
    --chars: string # Print specific characters from the secret
    --exit-codes # Print all exit codes and their meanings, then exit
    --version(-v) # print the version
    -h # Show command help
]

# age commands
export extern "gopass age" [
    --age-sshkeys # Load SSH keys from default SSH directory
    --age-ssh-key-path: path # Custom path to additional SSH key or directory of keys for age backend [$GOPASS_SSH_DIR]
    -h # Show command help
]

# Manage the age agent
export extern "gopass age agent" [
    -h # Show command help
]

# Start the age agent
export extern "gopass age agent start" [
    -h # Show command help
]

# Stop the age agent
export extern "gopass age agent stop" [
    -h # Show command help
]

# Check if the age agent is running and report the time left until it auto-locks, this will return 0 if the agent is running and 1 otherwise
export extern "gopass age agent status" [
    -h # Show command help
]

# Unlock the age agent
export extern "gopass age agent unlock" [
    -h # Show command help
]

# Lock the age agent
export extern "gopass age agent lock" [
    -h # Show command help
]

# List age identities used for decryption and encryption
export extern "gopass age identities" [
    -h # Show command help
]

# Add an existing age identity
export extern "gopass age identities add" [
    identity?: string@complete-none
    --file: path # Read the identity from this file (e.g. age-keygen output). Use - for stdin. Lines starting with # are ignored
    -h # Show command help
]

# Generate a new age identity
export extern "gopass age identities keygen" [
    --password: string # Password for the new key. Other users of this machine can read command line arguments; prefer the prompt or GOPASS_AGE_PAS...
    --pq # Generate a post-quantum hybrid (MLKEM768-X25519) identity
    -h # Show command help
]

# Re-encrypt the age identity keyring
export extern "gopass age identities reencrypt" [
    -h # Show command help
]

# Remove an identity
export extern "gopass age identities remove" [
    identity?: string@complete-none
    -h # Show command help
]

export alias "gopass age identities rm" = gopass age identities remove

# Configure the preferred order of age identities for decryption
export extern "gopass age identities sort" [
    -h # Show command help
]

# Print domain aliases
export extern "gopass alias" [
    -h # Show command help
]

# Decrypt all secrets and scan for weak or leaked passwords
export extern "gopass audit" [
    filter?: string@complete-paths
    --expiry-days: int # Check explicit expire metadata; warn for expired secrets and those expiring within this many days (0 checks only expired s...
    --format: string@complete-audit-formats # Output format. text, csv, html or json. Default: text
    --output-file(-o): path # Output filename. Used for csv and html
    --template: path # HTML template. If not set use the built-in default.
    --full # Print full details of all findings. Default: false
    --summary # Print a summary of the audit results. Default: true (print summary)
    -h # Show command help
]

# Decode and print content of a binary secret to stdout, or encode and insert from stdin
export extern "gopass cat" [
    secret?: string@complete-entries
    -h # Show command help
]

# Clone a password store from a git repository
export extern "gopass clone" [
    repo?: string@complete-none
    mount?: string@complete-folders
    --path: path # Path to clone the repo to
    --crypto: string@complete-crypto # Select crypto backend [age gpgcli openpgp plain]
    --storage: string@complete-storage # Select storage backend [cryptfs fossilfs gitfs gogit jjfs]
    --check-keys # Check for valid decryption keys. Generate new keys if none are found.
    -h # Show command help
]

# Bash and ZSH completion
export extern "gopass completion" [
    -h # Show command help
]

# Source for auto completion in bash
export extern "gopass completion bash" [
    -h # Show command help
]

# Source for auto completion in zsh
export extern "gopass completion zsh" [
    -h # Show command help
]

# Source for auto completion in fish
export extern "gopass completion fish" [
    -h # Show command help
]

# Source for auto completion in OpenBSD's ksh
export extern "gopass completion openbsdksh" [
    -h # Show command help
]

# Display and edit the configuration file
export extern "gopass config" [
    key?: string@complete-config-keys
    value?: string@complete-none
    --store: string@complete-stores # Set options to a specific store
    --unset # Unset the given configuration key
    -h # Show command help
]

# Unset a configuration key
export extern "gopass config unset" [
    key?: string@complete-config-keys
    -h # Show command help
]

# Copy secrets from one location to another
export extern "gopass copy" [
    source?: string@complete-paths
    destination?: string@complete-paths
    --force(-f) # Force to copy the secret and overwrite existing one
    --commit-message(-m): string # Set the commit message
    --interactive-commit(-i) # Open an editor for the commit message
    -h # Show command help
]

export alias "gopass cp" = gopass copy

# Easy creation of new secrets
export extern "gopass create" [
    secret?: string@complete-folders
    --store(-s): string@complete-stores # Which store to use
    --force(-f) # Force path selection
    -h # Show command help
]

export alias "gopass new" = gopass create

# Remove one or many secrets from the store
export extern "gopass delete" [
    secret?: string@complete-paths
    key?: string@complete-none
    --recursive(-r) # Recursive delete files and folders
    --force(-f) # Force to delete the secret
    --commit-message(-m): string # Set the commit message
    --interactive-commit(-i) # Open an editor for the commit message
    -h # Show command help
]

export alias "gopass remove" = gopass delete
export alias "gopass rm" = gopass delete

# Check your gopass installation for common issues
export extern "gopass doctor" [
    --verbose(-v) # Show passing checks in addition to warnings and errors
    --recipients # Run a detailed recipient consistency diagnostic (canonical IDs, missing keys, .public-keys/ status)
    -h # Show command help
]

# Edit new or existing secrets
export extern "gopass edit" [
    secret?: string@complete-paths
    --editor(-e): string # Use this editor binary
    --force # Force overwriting and encrypting even if none of your local keys is among the recipients
    --create(-c) # Create a new secret if none found
    --commit-message(-m): string # Set the commit message
    --interactive-commit(-i) # Open an editor for the commit message
    -h # Show command help
]

export alias "gopass set" = gopass edit

# Run a subprocess with a pre-populated environment
export extern "gopass env" [
    secret?: string@complete-entries
    ...command: string
    --keep-case # Do not capitalize the environment variable and instead retain the original capitalization
    --kc # Do not capitalize the environment variable and instead retain the original capitalization
    --stdin # Pipe the secret's password to the subprocess's stdin instead of setting an environment variable
    --file # Write each secret to a ramdisk temp file and export KEY_FILE=/path instead of KEY=value
    --exec # Replace the current process with the subprocess via exec(3) rather than spawning a child process (not supported on Windows)
    --allow-reserved # Allow entries to set variables that change how programs load and run code, such as PATH, LD_PRELOAD or BASH_ENV
    -h # Show command help
]

# Search for secrets
export extern "gopass find" [
    pattern?: string@complete-entries
    --unsafe(-u) # In the case of an exact match, display the password even if safecontent is enabled
    --regex(-r) # Interpret pattern as regular expression
    --json(-j) # Output matches as JSON array
    -h # Show command help
]

export alias "gopass search" = gopass find

# Check store integrity, clean up artifacts and possibly re-write secrets
export extern "gopass fsck" [
    filter?: string@complete-paths
    --decrypt # Decrypt and reencrypt during fsck.
    --store: string@complete-stores # Limit fsck to this mount point
    -h # Show command help
]

# Copy files from or to the password store
export extern "gopass fscopy" [
    source?: path
    destination?: path
    --force(-f) # Force copying even if source or destination is inside the password store
    -h # Show command help
]

# Move files from or to the password store
export extern "gopass fsmove" [
    source?: path
    destination?: path
    --force(-f) # Force moving even if source or destination is inside the password store
    -h # Show command help
]

# Generate a new password
export extern "gopass generate" [
    secret?: string@complete-paths
    key_or_length?: string@complete-none
    length?: string@complete-none
    --clip(-c) # Copy the generated password to the clipboard
    --print(-p) # Print the generated password to the terminal
    --force(-f) # Force to overwrite existing password
    --edit(-e) # Open secret for editing after generating a password
    --symbols(-s) # Use symbols in the password
    --generator(-g): string@complete-generators # Choose a password generator, use one of: cryptic, memorable, xkcd or external. Default: cryptic
    --strict # Require strict character class rules
    --force-regen # Force full re-generation, incl. evaluation of templates. Will overwrite the entire secret!
    --xkcd-sep: string # Word separator for generated XKCD passwords. If no separator is specified, the words are combined without spaces/separator...
    --sep: string # Word separator for generated XKCD passwords. If no separator is specified, the words are combined without spaces/separator...
    --xkcdsep: string # Word separator for generated XKCD passwords. If no separator is specified, the words are combined without spaces/separator...
    --xkcd-lang: string@complete-languages # Language to generate XKCD password from, currently only en (english, default) or de are supported
    --lang: string@complete-languages # Language to generate XKCD password from, currently only en (english, default) or de are supported
    --xkcdlang: string@complete-languages # Language to generate XKCD password from, currently only en (english, default) or de are supported
    --xkcd-capitalize # Capitalize first letter of each word in the generated XKCD password
    --xkcdcapitalize # Capitalize first letter of each word in the generated XKCD password
    --xkcd-numbers # Add a random number to the end of the generated XKCD password
    --xkcdnumbers # Add a random number to the end of the generated XKCD password
    --commit-message(-m): string # Set the commit message
    --interactive-commit(-i) # Open an editor for the commit message
    -h # Show command help
]

# Search for secrets files containing search-string when decrypted.
export extern "gopass grep" [
    needle?: string@complete-none
    --regexp(-r) # Interpret pattern as RE2 regular expression
    -h # Show command help
]

# Show password history
export extern "gopass history" [
    secret?: string@complete-entries
    --password(-p) # Include passwords in output
    -h # Show command help
]

export alias "gopass hist" = gopass history

# Initialize new password store.
export extern "gopass init" [
    ...recipients: string@complete-none
    --path(-p): path # Set the sub-store path to operate on
    --store(-s): string@complete-stores # Set the name of the sub-store
    --crypto: string@complete-crypto # Select crypto backend [age gpgcli openpgp plain]
    --storage: string@complete-storage # Select storage backend [cryptfs fossilfs fs gitfs gogit jjfs]
    -h # Show command help
]

# Insert a new secret
export extern "gopass insert" [
    secret?: string@complete-paths
    --echo(-e) # Display secret while typing
    --multiline(-m) # Insert using $EDITOR
    --force(-f) # Overwrite any existing secret and do not prompt to confirm recipients
    --append(-a) # Append data read from STDIN to existing data
    --commit-message: string # Set the commit message
    --interactive-commit(-i) # Open an editor for the commit message
    -h # Show command help
]

# List existing secrets
export extern "gopass list" [
    prefix?: string@complete-folders
    --limit(-l): int # Display no more than this many levels of the tree
    --flat(-f) # Print a flat list
    --folders(-d) # Print a flat list of folders
    --strip-prefix(-s) # Strip this prefix from filtered entries
    --json(-j) # Output as JSON array
    -h # Show command help
]

export alias "gopass ls" = gopass list

# Merge multiple secrets into one
export extern "gopass merge" [
    destination?: string@complete-paths
    ...sources: string@complete-entries
    --delete(-d) # Remove merged entries
    --force(-f) # Skip editor, merge entries unattended
    -h # Show command help
]

# Edit mounted stores
export extern "gopass mounts" [
    -h # Show command help
]

# Mount a password store
export extern "gopass mounts add" [
    alias_or_path?: path
    store_path?: path
    --create(-c) # Create a new store at this location
    -h # Show command help
]

export alias "gopass mounts mount" = gopass mounts add

# Umount an mounted password store
export extern "gopass mounts remove" [
    store?: string@complete-stores
    -h # Show command help
]

export alias "gopass mounts rm" = gopass mounts remove
export alias "gopass mounts unmount" = gopass mounts remove
export alias "gopass mounts umount" = gopass mounts remove

# Display mount provider versions
export extern "gopass mounts versions" [
    -h # Show command help
]

export alias "gopass mounts version" = gopass mounts versions

# Move secrets from one location to another
export extern "gopass move" [
    source?: string@complete-paths
    destination?: string@complete-paths
    --force(-f) # Force to move the secret and overwrite existing one
    --commit-message(-m): string # Set the commit message
    --interactive-commit(-i) # Open an editor for the commit message
    -h # Show command help
]

export alias "gopass mv" = gopass move

# Generate time- or hmac-based tokens
export extern "gopass otp" [
    secret?: string@complete-entries
    --alsoclip(-C) # Copy the time-based token and show it
    --clip(-c) # Copy the time-based token into the clipboard
    --qr(-q): string # Write QR code to FILE
    --chained(-p) # chain the token to the password
    --password(-o) # Only display the token
    --snip(-s) # Scan screen content to insert a OTP QR code into provided entry
    -h # Show command help
]

export extern "gopass totp" [
    secret?: string@complete-entries
    --alsoclip(-C) # Copy the time-based token and show it
    --clip(-c) # Copy the time-based token into the clipboard
    --qr(-q): string # Write QR code to FILE
    --chained(-p) # chain the token to the password
    --password(-o) # Only display the token
    --snip(-s) # Scan screen content to insert a OTP QR code into provided entry
    -h # Show command help
]
export extern "gopass hotp" [
    secret?: string@complete-entries
    --alsoclip(-C) # Copy the time-based token and show it
    --clip(-c) # Copy the time-based token into the clipboard
    --qr(-q): string # Write QR code to FILE
    --chained(-p) # chain the token to the password
    --password(-o) # Only display the token
    --snip(-s) # Scan screen content to insert a OTP QR code into provided entry
    -h # Show command help
]

# Manage and use passkeys (WebAuthn credentials)
export extern "gopass passkey" [
    rp_id?: string@complete-none
    -h # Show command help
]

export alias "gopass passkeys" = gopass passkey
export alias "gopass webauthn" = gopass passkey

# List passkeys
export extern "gopass passkey list" [
    rp_id?: string@complete-none
    -h # Show command help
]

export alias "gopass passkey ls" = gopass passkey list
export alias "gopass passkeys list" = gopass passkey list
export alias "gopass passkeys ls" = gopass passkey list
export alias "gopass webauthn list" = gopass passkey list
export alias "gopass webauthn ls" = gopass passkey list

# Create a new passkey
export extern "gopass passkey create" [
    rp_id?: string@complete-none
    user?: string@complete-none
    --algorithm(-a): string@complete-passkey-algorithms # Signature algorithm of the passkey. One of ES256, EdDSA or RS256
    --display-name(-n): string # Friendly name of the user account. Defaults to the user name
    --user-handle: string # Identifier of the user account at the relying party, base64url encoded. Defaults to a random one
    --challenge(-c): string # Challenge of the relying party, base64url encoded. Defaults to a random one
    --origin(-o): string # Origin of the web page that requests the passkey. Defaults to https://<rp-id>
    -h # Show command help
]

export alias "gopass passkey new" = gopass passkey create
export alias "gopass passkey register" = gopass passkey create
export alias "gopass passkeys create" = gopass passkey create
export alias "gopass passkeys new" = gopass passkey create
export alias "gopass passkeys register" = gopass passkey create
export alias "gopass webauthn create" = gopass passkey create
export alias "gopass webauthn new" = gopass passkey create
export alias "gopass webauthn register" = gopass passkey create

# Sign in with a passkey
export extern "gopass passkey assert" [
    rp_id_or_secret?: string@complete-entries
    --challenge(-c): string # Challenge of the relying party, base64url encoded
    --origin(-o): string # Origin of the web page that requests the assertion. Defaults to https://<rp-id>
    --credential: string # ID of the passkey to use, base64url encoded. Needed if more than one matches
    --user-verification: string@complete-user-verification # User verification requirement of the relying party. One of required, preferred or discouraged
    -h # Show command help
]

export alias "gopass passkey get" = gopass passkey assert
export alias "gopass passkey sign" = gopass passkey assert
export alias "gopass passkeys assert" = gopass passkey assert
export alias "gopass passkeys get" = gopass passkey assert
export alias "gopass passkeys sign" = gopass passkey assert
export alias "gopass webauthn assert" = gopass passkey assert
export alias "gopass webauthn get" = gopass passkey assert
export alias "gopass webauthn sign" = gopass passkey assert

# Remove a passkey
export extern "gopass passkey remove" [
    rp_id_or_secret?: string@complete-entries
    --credential: string # ID of the passkey to remove, base64url encoded. Needed if more than one matches
    --force(-f) # Remove the passkey without asking for confirmation
    -h # Show command help
]

export alias "gopass passkey rm" = gopass passkey remove
export alias "gopass passkey delete" = gopass passkey remove
export alias "gopass passkeys remove" = gopass passkey remove
export alias "gopass passkeys rm" = gopass passkey remove
export alias "gopass passkeys delete" = gopass passkey remove
export alias "gopass webauthn remove" = gopass passkey remove
export alias "gopass webauthn rm" = gopass passkey remove
export alias "gopass webauthn delete" = gopass passkey remove

# Import passkeys from a Credential Exchange Format file
export extern "gopass passkey import" [
    file?: path
    --overwrite # Allow overwriting existing passkeys with conflicting key material or lower signature counters
    -h # Show command help
]

export alias "gopass passkeys import" = gopass passkey import
export alias "gopass webauthn import" = gopass passkey import

# Export passkeys as a Credential Exchange Format file
export extern "gopass passkey export" [
    rp_id?: string@complete-none
    --output(-o): path # Write the export to this file instead of standard output. The file must not exist
    --force(-f) # Export unencrypted passkey private keys without asking for confirmation
    -h # Show command help
]

export alias "gopass passkeys export" = gopass passkey export
export alias "gopass webauthn export" = gopass passkey export

# Process a template file
export extern "gopass process" [
    template?: path
    --allow-path(-p): string@complete-folders # Restrict template secret access to the given path prefix (repeatable). Required unless --allow-all is set.
    --allow-all # Allow template access to all secrets in the store (use only for trusted templates).
    -h # Show command help
]

# Generate passwords
export extern "gopass pwgen" [
    length?: int
    count?: int
    --no-numerals(-0) # Do not include numerals in the generated passwords.
    --no-capitalize(-A) # Do not include capital letter in the generated passwords.
    --ambiguous(-B) # Do not include characters that could be easily confused with each other, like '1' and 'l' or '0' and 'O'
    --symbols(-y) # Include at least one symbol in the password.
    --one-per-line(-1) # Print one password per line
    --xkcd(-x) # Use multiple random english words combined to a password. By default, space is used as separator and all words are lowercase
    --xkcd-sep: string # Word separator for generated xkcd style password. If no separator is specified, the words are combined without spaces/sepa...
    --sep: string # Word separator for generated xkcd style password. If no separator is specified, the words are combined without spaces/sepa...
    --xkcdsep: string # Word separator for generated xkcd style password. If no separator is specified, the words are combined without spaces/sepa...
    --xs: string # Word separator for generated xkcd style password. If no separator is specified, the words are combined without spaces/sepa...
    --xkcd-lang: string@complete-languages # Language to generate password from, currently only en (english, default) or de are supported
    --lang: string@complete-languages # Language to generate password from, currently only en (english, default) or de are supported
    --xkcdlang: string@complete-languages # Language to generate password from, currently only en (english, default) or de are supported
    --xl: string@complete-languages # Language to generate password from, currently only en (english, default) or de are supported
    --xkcd-capitalize # Capitalize first letter of each word in generated xkcd style password. This flag implies -xkcd
    --xkcdcapitalize # Capitalize first letter of each word in generated xkcd style password. This flag implies -xkcd
    --xc # Capitalize first letter of each word in generated xkcd style password. This flag implies -xkcd
    --xkcd-numbers # Add a random number to the end of the generated xkcd style password. This flag implies -xkcd
    --xkcdnumbers # Add a random number to the end of the generated xkcd style password. This flag implies -xkcd
    --xn # Add a random number to the end of the generated xkcd style password. This flag implies -xkcd
    --memorable(-m) # Use the memorable (word-based) password generator. The requested length is a minimum (output may be longer). Incompatible ...
    --memorable-capitalize # Capitalize (some) words in the generated memorable password. This flag implies --memorable
    --memorablecapitalize # Capitalize (some) words in the generated memorable password. This flag implies --memorable
    --mc # Capitalize (some) words in the generated memorable password. This flag implies --memorable
    -h # Show command help
]

# Edit recipient permissions
export extern "gopass recipients" [
    prefix?: string@complete-folders
    --pretty # Pretty print recipients
    --json(-j) # Output recipients as JSON array
    -h # Show command help
]

# List recipients in a subtree
export extern "gopass recipients list" [
    prefix?: string@complete-folders
    --pretty # Pretty print recipients
    --json(-j) # Output recipients as JSON array
    -h # Show command help
]

# Update recipients.hash
export extern "gopass recipients ack" [
    --store: string@complete-stores # Store to operate on
    -h # Show command help
]

export alias "gopass recipients acknowledge" = gopass recipients ack

# Canonicalize all recipient IDs in a store
export extern "gopass recipients canonicalize" [
    --store: string@complete-stores # Store to operate on
    -h # Show command help
]

export alias "gopass recipients canon" = gopass recipients canonicalize

# Add any number of Recipients to any store
export extern "gopass recipients add" [
    ...recipients: string@complete-none
    --store: string@complete-stores # Store to operate on
    --force # Force adding non-existing keys
    -h # Show command help
]

export alias "gopass recipients authorize" = gopass recipients add

# Remove any number of Recipients from any store
export extern "gopass recipients remove" [
    ...recipients: string@complete-none
    --store: string@complete-stores # Store to operate on
    --force # Force adding non-existing keys
    -h # Show command help
]

export alias "gopass recipients rm" = gopass recipients remove
export alias "gopass recipients deauthorize" = gopass recipients remove

# Update public keys of recipients in the store
export extern "gopass recipients update" [
    --store: string@complete-stores # Store to operate on
    -h # Show command help
]

export alias "gopass recipients refresh" = gopass recipients update

# Reorganize a password store by editing a text file
export extern "gopass reorg" [
    prefix?: string@complete-folders
    -h # Show command help
]

# Run a D-Bus Secret Service daemon backed by gopass
export extern "gopass secret-service" [
    -h # Show command help
]

# Start the Secret Service daemon (blocks until interrupted)
export extern "gopass secret-service serve" [
    --replace # Replace any existing Secret Service provider (e.g. GNOME Keyring)
    --prefix: string@complete-folders # gopass path prefix under which secrets are stored
    --notify-on-access # Send a desktop notification whenever a secret is read
    --start-locked # Start with all persistent collections locked
    -h # Show command help
]

# Check whether a Secret Service provider is running
export extern "gopass secret-service status" [
    -h # Show command help
]

# Install the systemd user unit and D-Bus session activation file
export extern "gopass secret-service install" [
    -h # Show command help
]

# Remove the systemd user unit and D-Bus session activation file
export extern "gopass secret-service uninstall" [
    -h # Show command help
]

# Initialize a new password store
export extern "gopass setup" [
    --remote: string # URL to a git remote, will attempt to join this team
    --team: string # Name of the team to create or join (may contain slashes). Also used as the local mount point.
    --alias: string # Name of the team to create or join (may contain slashes). Also used as the local mount point.
    --create-team # Create a new team instead of joining an existing one
    --create # Create a new team instead of joining an existing one
    --name: string # Firstname and Lastname for unattended GPG key generation
    --email: string # EMail for unattended GPG key generation
    --crypto: string@complete-crypto # Select crypto backend [age gpgcli openpgp plain]
    --storage: string@complete-storage # Select storage backend [cryptfs fossilfs fs gitfs gogit jjfs]
    -h # Show command help
]

# Display the content of a secret
@complete complete-display
export extern "gopass show" [
    ...args: string
    --renew-expired # Prompt to renew an expired entry
    --yes(-y) # Always answer yes to yes/no questions
    --alsoclip(-C) # Copy the password and show everything
    --qr # Print the password as a QR Code
    --qrbody # Print the body as a QR Code
    --unsafe(-u) # Display secret content despite safecontent
    --safe(-s) # Do not display unsafe content (e.g. the password) even if safecontent is disabled
    --password(-o) # Display only the password. Takes precedence over all other flags.
    --revision(-r): string # Show exact revision or -N for the Nth oldest revision
    --noparsing(-n) # Do not parse the output.
    --nofuzzysearch # Do not start fuzzy search when an entry is not found
    --nosync # Disable auto-sync
    --chars: string # Print specific characters from the secret
    -h # Show command help
]

# Compute the SHA256 checksum
export extern "gopass sum" [
    secret?: string@complete-entries
    -h # Show command help
]

export alias "gopass sha" = gopass sum
export alias "gopass sha256" = gopass sum

# Sync all local stores with their remotes
export extern "gopass sync" [
    --store(-s): string@complete-stores # Select the store to sync
    -h # Show command help
]

# Edit templates
export extern "gopass templates" [
    -h # Show command help
]

# Show a secret template.
export extern "gopass templates show" [
    prefix?: string@complete-folders
    -h # Show command help
]

export alias "gopass templates cat" = gopass templates show

# Edit secret templates.
export extern "gopass templates edit" [
    prefix?: string@complete-folders
    -h # Show command help
]

export alias "gopass templates create" = gopass templates edit
export alias "gopass templates new" = gopass templates edit

# Remove secret templates.
export extern "gopass templates remove" [
    prefix?: string@complete-folders
    -h # Show command help
]

export alias "gopass templates rm" = gopass templates remove

# Check for updates
export extern "gopass update" [
    --pre # Include pre-releases (e.g. release candidates)
    -h # Show command help
]

# Display version
export extern "gopass version" [
    -h # Show command help
]

# Additional commands found in the supplied Fish script. These are
# accepted by gopass 1.18.1 but hidden from its top-level help.

# Convert a store between backends.
export extern "gopass convert" [
    --store: string@complete-stores # Select store
    --move # Replace the store with the converted copy
    --crypto: string@complete-crypto # Encryption backend
    --storage: string@complete-storage # Storage backend
    -h # Show command help
]

# Execute Git in a password store.
export extern "gopass git" [
    --store: string@complete-stores # Select store
    ...args: string
    -h # Show command help
]

# Create an entry symlink within a mounted store.
export extern "gopass link" [
    source?: string@complete-entries
    destination?: string@complete-paths
    -h # Show command help
]
export alias "gopass ln" = gopass link
export alias "gopass symlink" = gopass link

# Pull a store from its remote.
export extern "gopass pull" [
    remote?: string@complete-none
    branch?: string@complete-none
    --store(-s): string@complete-stores # Select store
    -h # Show command help
]

# Push a store to its remote.
export extern "gopass push" [
    remote?: string@complete-none
    branch?: string@complete-none
    --store(-s): string@complete-stores # Select store
    -h # Show command help
]

# Work with the revision-control backend.
export extern "gopass rcs" [
    -h # Show command help
]

export extern "gopass rcs init" [
    --store: string@complete-stores # Select store
    --name: string # Git author name
    --username: string # Alias for --name
    --email: string # Git author email
    --useremail: string # Alias for --email
    --storage: string@complete-storage # Storage backend
    -h # Show command help
]

export extern "gopass rcs status" [
    --store: string@complete-stores # Select store
    -h # Show command help
]

# Lock the age agent.
export extern "gopass age lock" [
    -h # Show command help
]

# Clear clipboard (internal).
export extern "gopass unclip" [
    --timeout: int # Seconds to wait
    --force # Clear despite a mismatched checksum
    -h # Show command help
]

# Show help for a command.
def complete-help [] { [age alias audit cat clone completion config copy create delete doctor edit env find fsck fscopy fsmove generate grep history init insert list merge mounts move otp passkey process pwgen recipients reorg secret-service setup show sum sync templates update version help convert git link pull push rcs unclip] }
export extern "gopass help" [command?: string@complete-help]
export alias "gopass h" = gopass help
