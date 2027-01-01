# The faults of inside-reads.txt, for gaps in inside-reads-test.sh, which says what a fault is and makes the input:
#   F <path>          a file under tools/
#   T <line>          a line of the table
#   W <path>:<word>   a word of a script, its comment lines left out

function covered(path, row,   n, i, p) {
  if (path in always) return 1
  n = split(row, p, " ")
  for (i = 1; i <= n; i++) if (path == p[i] || index(path, p[i] "/") == 1) return 1
  return 0
}

# tools/part-$x.sh names every file that begins like that.
function add_begins(   path, n, i, p, f) {
  for (path in begins) {
    n = split(begins[path], p, " ")
    for (i = 1; i <= n; i++) for (f in files) if (index(f, p[i]) == 1) names[path] = names[path] " " f
  }
}

# row_paths <name>: the row's paths, its sets written out; prints the ones that are no path or not there.
function row_paths(name,   n, i, p, text) {
  n = split(row[name], p, " ")
  for (i = 1; i <= n; i++) {
    if (p[i] ~ /^@/ && p[i] in row && name !~ /^@/) text = text " " row[p[i]]
    else if (p[i] ~ /[*?[!@]/) print name ": " p[i] " is no plain path"
    else {
      text = text " " p[i]
      if (!(p[i] in files) && !(p[i] in dirs)) print name ": " p[i] " is not there"
    }
  }
  return text
}

# script_gaps <name> <paths>: what the script, or a file of its row, names and the row leaves out.
function script_gaps(name, text,   script, path, n, i, p) {
  script = "tools/tests/" name
  if (!(script in files)) { print name " is no script"; return }
  for (path in names) {
    if (path != script && (path in ends || !covered(path, text))) continue
    n = split(names[path], p, " ")
    for (i = 1; i <= n; i++)
      if (p[i] != script && !covered(p[i], text)) print name ": " path " names " p[i]
  }
}

# unkeyed_parts: what a file of every key names, when no key holds it. Not check.sh: no script with a row runs it in
# place. A test script or a table it names is no part of it.
function unkeyed_parts(   path, n, i, p) {
  for (path in always) {
    if (path == "tools/check.sh") continue
    n = split(names[path], p, " ")
    for (i = 1; i <= n; i++)
      if (!(p[i] in ends) && p[i] !~ /-test[.]sh$|[.]txt$/) print path " names " p[i] ", which no key holds"
  }
}

BEGIN {
  n = split("check.sh check-par.sh check-cache.sh check-memory.sh selftest.sh selftest-remember.sh " \
    "affected-reads.sh", a, " ")
  for (i = 1; i <= n; i++) always["tools/" a[i]] = ends["tools/" a[i]] = 1
  ends["tools/affected.sh"] = 1
}

/^F / {
  path = substr($0, 3)
  files[path] = 1
  for (dir = path; sub("/[^/]*$", "", dir); ) dirs[dir] = 1
  if (path ~ /\/fixtures\/|\/README|\/\.gitignore$/) next # names that many folders have
  base = path; sub(".*/", "", base)
  where[base] = where[base] " " path
}

/^T / {
  line = substr($0, 3)
  if (line ~ /^[[:space:]]*(#|$)/) next
  split(line, field, "|")
  name = field[1]; gsub(/[[:space:]]/, "", name)
  if (field[3] ~ /^[[:space:]]*$/) print name " has no reason"
  if (name in row) print name " has two rows"
  row[name] = field[2]
  order[++rows] = name
}

/^W / {
  line = substr($0, 3)
  at = index(line, ":")
  path = substr(line, 1, at - 1); word = substr(line, at + 1)
  if (word ~ /[$]/) {
    sub(/.*tools\//, "tools/", word); sub(/[$].*/, "", word)
    begins[path] = begins[path] " " word
  } else if (word ~ /fixtures\//) {
    sub(/^tests\//, "", word)
    if (("tools/tests/" word) in dirs) names[path] = names[path] " tools/tests/" word
  } else if (word in where) names[path] = names[path] where[word]
}

END {
  if (!rows) print "no rows"
  add_begins()
  for (r = 1; r <= rows; r++) {
    text = row_paths(order[r])
    if (order[r] !~ /^@/) script_gaps(order[r], text)
  }
  unkeyed_parts()
}
