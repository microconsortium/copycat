# Managed by the template: change it there. Reads the event of a tool call and
# prints what is wrong with it: `hooks`, `secret` or the path that it edits.

def secret: test("(^|/)(\\.env(\\*|\\.(?!example$|sops\\.).*)?|[^/]*\\.local\\.toml)$");

# The body of a here-document is data.
def no_heredocs:
  "(?<!<)<<-?[ \\t]*['\"\\\\]?(?<end>[A-Za-z_][\\w.-]*+)['\"]?(?<rest>[^\\n]*)\\n(?:[\\s\\S]*?\\n)??\\t*\\k<end>(?=\\n|$)" as $heredoc
  | gsub("\r"; "") | until(test($heredoc) | not; sub($heredoc; .rest));

# The words of each command in a line, without comments. A quoted text with a
# space becomes `_`, but a `$(` in double quotes is a command too.
def commands:
  [scan("#[^\\n]*|'[^']*'|\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|\\\\[\\s\\S]|[^\\s'\"\\\\]+|\\s+|.")]
  | (.[] | select(startswith("\"")) | scan("\\$\\(([^()]*)\\)")[0] | commands),
    (map(if startswith("#") then ""
         elif test("^['\"\\\\]") then .[1:-1] | if test("[\\s;&|()<>`]") then "_" else . end
         else . end)
      | add // "" | splits("[;&|()`\\n]+")
      | gsub("[0-9]*>+\\s*\\S*"; "") | gsub("<\\s*"; " <") | [splits("\\s+") | select(. != "")]);

# Drops what may stand before the name of a command.
def unwrap:
  if .[0] // "" | test("^(\\w+=.*|[!{]|if|then|elif|else|while|until|do|sudo|env|command|exec|time|npx)$") then .[1:] | unwrap
  elif .[0] == "timeout" then .[2:] | unwrap
  elif .[0] == "mise" and index("--") then .[index("--") + 1:] | unwrap
  else . end;

def bypasses_hook:
  (join(" ") | test("^((export|env|\\w+=\\S*) )*LEFTHOOK=(0|false)( |$)"))
  or (unwrap
    | (.[:2] == ["lefthook", "uninstall"])
      or (.[0] == "git" and (
        any(.[]; test("^core\\.hookspath="; "i"))
        or (.[1] == "config" and any(.[:-1][]; test("^core\\.hookspath$"; "i")))
        or (any(.[]; IN("commit", "push", "merge")) and any(.[]; . == "--no-verify"))
        or any(.[index("commit") // length:index("--") // length][]; test("^-[aeiopqsvz]*n")))));

# The first word after grep and the like is a pattern, not a file.
def reads_secret:
  any(.[]; startswith("<") and (.[1:] | secret))
  or (unwrap
    | if .[0] // "" | IN("cat", "head", "tail", "less", "more", "bat", "source", ".") then any(.[]; secret)
      elif .[0] // "" | IN("grep", "rg", "sed", "awk", "jq") then
        (.[-1] | secret) and (map(select(test("^-|^[0-9]+$|\\*") | not)) | length > 2)
      else false end);

.cwd as $cwd
| (.tool_name // .toolCall.name) as $tool
| (.tool_input // .toolCall.args) as $input
| ($input | .command // .CommandLine // "") as $command
| ($input | .file_path // .notebook_path // .Path // "") as $path
| if $tool == "apply_patch" then
    $command | scan("(?m)^\\*\\*\\* (?:(?:Add|Update|Delete) File|Move to): (.+?)\\s*$")[0]
    | if startswith("/") then . else $cwd + "/" + . end
  elif $command != "" then
    $command | no_heredocs | commands
    | (select(bypasses_hook) | "hooks"), (select(reads_secret) | "secret")
  elif $tool == "read_file" then $path | select(secret) | "secret"
  else $path end
