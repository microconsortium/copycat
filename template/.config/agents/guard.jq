# Managed by the template: change it there. Reads the event of a tool call from
# any agent and prints what it touches, one `<rule> <tab> <path>` a line. The
# rules: `hooks` bypasses a git hook, `read` and `write` name a file, `cd` is
# the folder of the paths after it, `open` and `close` are those of a subshell.

# The body of a here-document is data. Only a shell runs it as commands.
def no_heredocs:
  split("\n") as $lines
  | reduce range($lines | length) as $i ({ out: [], ends: [], keep: false };
      $lines[$i] as $line
      | if .ends != [] then
          if ($line | sub("^\t+"; "")) == .ends[0] then .ends |= .[1:]
          elif .keep then .out += [$line]
          else . end
        else
          .out += [$line]
          | if $line | contains("<<") then
              .ends = [$line | scan("(?<!<)<<-?[ \\t]*[\"'\\\\]?([A-Za-z_][\\w.-]*)")[0]
                | . as $end | select(any($lines[$i + 1:][]; sub("^\t+"; "") == $end))]
              | .keep = ($line | test("(^|[;&|(])\\s*(sh|bash|dash|zsh)(\\s+-\\w+)*\\s*<<"))
            else . end
        end)
  | .out | join("\n");

# The command substitutions in a double-quoted text.
def substitutions:
  gsub("\\\\[\\s\\S]"; "")
  | match("\\$(?<p>\\((?:[^()'\"]|'[^']*'|\"[^\"]*\"|\\g<p>)*\\))|`[^`]*`"; "g").string
  | if startswith("$") then .[2:-1] else .[1:-1] end;

# The words of a command line, without quotes and comments. An operator, a line
# end and a redirect are words of their own, marked by "op".
def words:
  [ scan("#[^\\n]*|[0-9]*[<>]+[&|]?|(?:[^\\s;&|()<>\"'\\\\`]|\\\\[\\s\\S]|\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|'[^']*')+|[;&|()`\\n]+")
    | if startswith("#") then empty
      elif test("^([0-9]*[<>]+[&|]?|[;&|()`\\n]+)$") then { op: . }
      else [scan("\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|'[^']*'|\\\\[\\s\\S]|[^\"'\\\\]+")]
        | { w: (map(if startswith("'") then .[1:-1]
              elif startswith("\"") then .[1:-1] | gsub("\\\\(?<c>[\"\\\\$`])"; .c)
              elif startswith("\\") then .[1:] | sub("^\\n$"; "")
              else . end) | add // ""),
            subs: [.[] | select(test("^\"[\\s\\S]*(\\$\\(|`)")) | substitutions] } end ];

# The commands of a line: { env, args, in, out }, with the redirects apart, and
# { scope } where a subshell opens or closes.
def commands:
  def flush: .done += [{ env, args, in, out }] | .env = [] | .args = [] | .in = [] | .out = [] | .to = null;
  reduce (.[], { op: ";" }) as $t ({ done: [], env: [], args: [], in: [], out: [], to: null, depth: 0 };
    if $t.op then
      if $t.op | test("[<>]") then .to = $t.op
      else flush | reduce ($t.op | scan("[()]")) as $c (.;
          if $c == "(" then .depth += 1 | .done += [{ scope: "open" }]
          elif .depth > 0 then .depth -= 1 | .done += [{ scope: "close" }]
          else . end) end
    elif .to then
      (if .to | test(">") then .out += [$t.w] elif .to | test("<<") then . else .in += [$t.w] end) | .to = null
    elif .args == [] and ($t.w | test("^[A-Za-z_][A-Za-z0-9_]*=")) then .env += [$t.w]
    else .args += [$t.w] end)
  | .done[] | select(.scope or .args != [] or .env != [] or .in != [] or .out != []);

# The command behind a keyword or a wrapper, such as `sudo` or `mise x --`.
def unwrap:
  # Drops the options, those of $valued with their value, and `NAME=value`.
  def options($valued):
    until(.args == [] or (.args[0] | test("^-|^[A-Za-z_][A-Za-z0-9_]*=") | not);
      if .args[0] | test("^-") then .args |= .[if .[0] | test("^-[" + $valued + "]$") then 2 else 1 end:]
      else .env += [.args[0]] | .args |= .[1:] end);
  (.args[0] // "") as $name
  | if $name | IN("if", "then", "elif", "else", "while", "until", "do", "!", "{") then .args |= .[1:] | unwrap
    elif $name == "mise" and (.args[1] | IN("x", "exec")) and (.args | index("--")) then
      .args |= .[index("--") + 1:] | unwrap
    elif $name | IN("sudo", "env", "command", "exec", "time", "nohup", "npx", "bunx") then
      .args |= .[1:] | options("ugCp") | unwrap
    elif $name == "xargs" then .args |= .[1:] | options("nIPLsEd") | unwrap
    elif $name | IN("timeout", "nice") then
      .args |= .[1:] | options("ksn") | (if $name == "timeout" then .args |= .[1:] else . end) | unwrap
    else . end;

def options: map(select(startswith("-")));
def operands: map(select(startswith("-") | not));

# The files of a command whose first operand is a pattern or a program. A short
# option of $valued and a long one here take the next word, --arg two of them.
def files($valued):
  reduce .[] as $word ({ files: [], skip: 0, given: false, rest: false };
    if .skip > 0 then .skip -= 1
    elif .rest or ($word | startswith("-") | not) then .files += [$word]
    elif $word == "--" then .rest = true
    else
      .given = (.given or ($word | test("^-[a-zA-Z]*[ef]$|^-[ef].|^--(regexp|file|expression|from-file)")))
      | if $word | test("^--(arg|argjson|slurpfile|rawfile)$") then .skip = 2
        elif $word | test("^-[a-zA-Z]*[" + $valued + "]$|^--(regexp|file|expression|from-file|include|exclude|exclude-dir|glob|iglob|type|type-not|max-count|context|after-context|before-context|indent)$") then .skip = 1
        else . end end)
  | if .given then .files else .files[1:] end | .[];

# What a git command touches. Its global options come before the name of the
# subcommand, and only `commit` has -n for --no-verify.
def git:
  def subcommand:
    if .[0] // "" | IN("-C", "-c", "--git-dir", "--work-tree", "--namespace") then .[2:] | subcommand
    elif .[0] // "" | startswith("-") then .[1:] | subcommand
    else . end;
  (.[1:] | subcommand) as $sub
  | .[1:length - ($sub | length)] as $global
  | ($sub[1:] | .[:index("--") // length]) as $args
  | ($args | map(ascii_downcase) | index("core.hookspath")) as $key
  | (select(($global | any(ascii_downcase | startswith("core.hookspath=")))
        or ($args | any(test("^--no-verify?$")))
        or ($sub[0] == "commit" and ($args | any(test("^-[aeiopqsvz]*n"))))
        or ($sub[0] == "config" and $key != null
          and (($args | length) > $key + 1 or ($args | any(IN("unset", "--unset"))))))
      | ["hooks", "git"]),
    (select($sub[0] | IN("rm", "mv")) | $sub[1:] | operands[] | ["write", .]);

def touches:
  (gsub("\r\n"; "\n") | no_heredocs | words) as $words
  | ($words[].subs[]? | touches),
    ($words | commands
      | if .scope then [.scope, "-"] else unwrap
        | (.env[], (select(.args[0] == "export") | .args[]) | select(test("^LEFTHOOK=(0|false)$")) | ["hooks", "lefthook"]),
          (.in[] | ["read", .]),
          (.out[] | ["write", .]),
          (.args as $args | ($args[0] // "" | sub(".*/"; "")) as $name | $args[1:]
            | if $name == "git" then $args | git
              elif $name == "lefthook" then select(.[0] == "uninstall") | ["hooks", "lefthook"]
              elif $name == "cd" then operands[:1][] | ["cd", .]
              elif $name == "chmod" then operands[] | select(test("\\.git/hooks/")) | ["write", .]
              elif $name | IN("sh", "bash", "zsh", "dash") then
                select(options | any(test("^-[a-z]*c$"))) | operands[0] // empty | touches
              elif $name | IN("source", ".", "cat", "tac", "nl", "head", "tail", "less", "more", "bat", "od", "xxd",
                "hexdump", "strings", "base64", "sort", "uniq", "cut", "diff") then operands[] | ["read", .]
              elif ($name == "sed" and (options | any(test("^-[nErsz]*[iI]|^--in-place"))))
                or ($name == "perl" and (options | any(test("^-[0-9lnpwas]*i"))))
                or ($name == "yq" and (options | any(test("^-[a-zA-Z]*i$|^--inplace$")))) then
                operands[] | ["write", .]
              elif $name | IN("grep", "egrep", "fgrep") then files("ABCmefdD") | ["read", .]
              elif $name == "rg" then files("ABCmefgtTEjMr") | ["read", .]
              elif $name == "awk" then files("Fvf") | ["read", .]
              elif $name | IN("sed", "jq", "yq") then files("efL") | ["read", .]
              elif $name | IN("tee", "rm", "truncate") then operands[] | ["write", .]
              elif $name == "mv" then (operands[:-1][] | ["read", .], ["write", .]), (operands[-1:][] | ["write", .])
              elif $name | IN("cp", "ln", "install") then
                (operands[:-1][] | ["read", .]), (operands[-1:][] | ["write", .])
              else empty end) end);

# Each agent has its own names for the same fields and tools.
(.tool_name // .toolCall.name // .tool // "" | ascii_downcase) as $tool
| (.tool_input // .toolCall.args // .input // {}) as $input
| ($input | .file_path // .notebook_path // .path // .Path // null) as $path
| ($input | .command // .CommandLine // .patchText // .patch // "" | if type == "array" then join(" ") else . end) as $text
| (["cd", ($input.workdir // .cwd)] | select(.[1])),
  if $tool | IN("bash", "shell", "run_command") then $text | touches
  elif $tool | IN("read", "grep", "read_file") then ["read", $path], ["read", $input.glob]
  elif $tool | IN("apply_patch", "patch") then
    $text | scan("(?m)^\\*\\*\\* (?:(?:Add|Update|Delete) File|Move to): (.+?)\\s*$") | ["write", .[0]]
  elif $tool | IN("edit", "write", "notebookedit", "write_file", "edit_file") then ["write", $path]
  else empty end
| select(.[1] // "" != "")
# The folder of the project under its other names. A line of its own a path.
| .[1] |= (sub("^(\\$PWD|\\$\\{PWD\\}|\\$CLAUDE_PROJECT_DIR|\\$\\(git rev-parse --show-toplevel\\))(/|$)"; "./") | gsub("[\\n\\t]"; " "))
| join("\t")
