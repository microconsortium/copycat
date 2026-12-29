# Managed by the template: change it there. What hadolint and droast do not
# check in a Dockerfile.

FNR == 1 {
  top = 1
  step = ""
}

# BuildKit reads directives until the first line that is none.
!/^#[ \t]*[A-Za-z][A-Za-z0-9]*[ \t]*=/ { top = 0 }
top && /^#[ \t]*check[ \t]*=(.*;)?[ \t]*error=true/ { strict[FILENAME] = 1 }

# A step goes on after a backslash, and a comment may stand in between.
/^[ \t]*#/ { next }
{ step = step $0 }
/\\[ \t]*$/ { next }

toupper(step) ~ /^[ \t]*(ONBUILD[ \t]+)?ADD[ \t].*HTTPS?:\/\// && step !~ /--checksum=|\.git([?#"\\ \t]|$)/ {
  print FILENAME ":" FNR ": a download needs ADD --checksum=sha256:<hash>"
  failed = 1
}
{ step = "" }

END {
  for (i = 1; i < ARGC; i++)
    if (!(ARGV[i] in strict)) {
      print ARGV[i] ": needs # check=error=true at the top"
      failed = 1
    }
  exit failed
}
