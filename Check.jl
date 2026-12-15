# Check.jl: run every DayXX script in a folder, time it, capture its answers,
# and (optionally) check them against a file of known-correct answers.
#
# Usage:
#   julia Check.jl FOLDER [options]
#
# Options:
#   --name NAME          whose code this is (written to the Name column; blank if left out)
#   --save-answers       store this run's answers as the known-correct ones (use on your own code).
#                        Your own row is marked against them straight away, and any answer that
#                        differs from the one already saved is reported before it is replaced.
#   --answers FILE       known-correct answers file   (default: answers.csv next to this script)
#   --out FILE           results file, one row per person (default: results.csv next to this script).
#                        Running the same --name again updates that person's row; with no --name,
#                        rows are matched by folder instead. Columns you add yourself are kept.
#
#   Puzzle inputs. Everyone's Advent of Code input is different, so a friend's code has to run
#   on YOUR input to be checked against your answers:
#   --inputs DIR         folder holding your puzzle inputs (searched up to 3 folders deep).
#                        The code being tested is copied to a temporary folder (the original is
#                        never touched), and before each day runs, your input for that day is
#                        copied over theirs. Their input file is found with --input-pattern;
#                        if they have none, yours is copied in under its own name.
#   --input-as NAMES     the file name(s) their code reads, when that isn't found automatically.
#                        {day} is the day number and {day2} the day with a leading zero, e.g.
#                        --input-as "input{day2}.txt"    --input-as "inputs/day{day}.txt,input.txt"
#   --input-pattern RE   how to recognise input files by name; group 1 must be the day number
#                        (default matches Day01.txt, input_7.txt, 07.in, day-12 and so on;
#                        names containing test, sample, example or demo are ignored)
#   --stdin              feed the day's input file to the script's standard input,
#                        for code written to be run as   python3 day01.py < input.txt
#
#   Running:
#   --cmd "TEMPLATE"     command used to run each file (default: chosen from the file extension).
#                        Placeholders: {file} the script, {day}, {day2}, {input} the day's input
#                        file, {bin} a scratch path for a compiled program, {dir} the script's folder.
#                        A command containing && | ; < > is run through sh automatically, e.g.
#                        --cmd "gcc -O2 {file} -o {bin} && {bin}"     --cmd "python3 {file} {input}"
#   --ext LIST           only treat files with these extensions as solutions, e.g. --ext c or --ext py,jl
#                        (without it, input files, compiled programs and other non-code files are skipped)
#   --days LIST          which days to run, e.g. 1-11 or 3,5,7   (default: every day found)
#   --timeout SECONDS    stop a script, and anything it started, after this long (default: 300)
#   --pattern REGEX      how to find day files; group 1 must be the day number
#                        (default: Day01.jl, day_1.py, DAY-07.go, Day2_Travelling_Robot.py and so on,
#                        in the top level of FOLDER)
#   --no-baseline        don't measure start-up time (see Timing below)
#
# Timing: a day's "time" is the wall-clock time of the whole run. Before the first day of each
# language, the script times an empty program run the same way (best of 3), and "net" is the
# day's time minus that start-up cost. Net still includes compiling the solution itself
# (Julia's JIT, go run, gcc), which an empty program can't account for.
# "Total seconds" and "Net seconds" only add up days that ran and printed answers. Days that
# crashed, timed out or printed nothing are listed under "Failed days" instead.
#
# Answers: the script looks for lines like "Part 1: 123", "part 1 answer = 123", "Part one: 123",
# "P1: 123", "(pt 2) is: 456" or "Answer 2 = 456". A timing after the answer ("123 (took 0.4 s)"), a second part on
# the same line, and lines marked sample/test/example are all handled. If nothing is labelled and
# the script prints just one or two lines, those are taken as part 1 and part 2.
#
# Examples:
#   julia Check.jl /Users/er19801/Advent-of-code/2026 --name Me --save-answers
#   julia Check.jl ~/Downloads/alice-aoc --name Alice --inputs /Users/er19801/Advent-of-code/2026
#   julia Check.jl ~/Downloads/bob-aoc --name Bob --ext c --cmd "gcc -O2 {file} -o {bin} && {bin}" \
#         --inputs /Users/er19801/Advent-of-code/2026 --input-as "input{day2}.txt"

using Dates

const RUNNERS = Dict(
    ".jl"   => "julia {file}",
    ".py"   => "python3 {file}",
    ".js"   => "node {file}",
    ".mjs"  => "node {file}",
    ".ts"   => "npx tsx {file}",
    ".rb"   => "ruby {file}",
    ".r"    => "Rscript {file}",
    ".go"   => "go run {file}",
    ".java" => "java {file}",
    ".hs"   => "runghc {file}",
    ".pl"   => "perl {file}",
    ".php"  => "php {file}",
    ".lua"  => "lua {file}",
    ".sh"   => "bash {file}",
    ".exs"  => "elixir {file}",
    ".kts"  => "kotlinc -script {file}",
    ".swift"=> "swift {file}",
)

const LANGUAGES = Dict(
    ".jl"=>"Julia", ".py"=>"Python", ".js"=>"JavaScript", ".mjs"=>"JavaScript", ".ts"=>"TypeScript",
    ".rb"=>"Ruby", ".r"=>"R", ".go"=>"Go", ".java"=>"Java", ".hs"=>"Haskell", ".pl"=>"Perl",
    ".php"=>"PHP", ".lua"=>"Lua", ".sh"=>"Shell", ".exs"=>"Elixir", ".kts"=>"Kotlin", ".swift"=>"Swift",
    ".c"=>"C", ".cpp"=>"C++", ".rs"=>"Rust", ".cs"=>"C#", ".kt"=>"Kotlin",
)

# files that are never solutions, even with --cmd
const NOT_CODE = Set(["", ".txt", ".in", ".input", ".dat", ".csv", ".tsv", ".json", ".md", ".out",
                      ".log", ".o", ".obj", ".exe", ".class", ".bin", ".pyc", ".hi", ".dyn_hi",
                      ".dyn_o", ".lock", ".toml", ".yaml", ".yml"])

# a program that does nothing, for timing each language's start-up ("" for an empty file)
const EMPTY_PROGRAM = Dict(
    ".c"    => "int main(void) { return 0; }\n",
    ".cpp"  => "int main() { return 0; }\n",
    ".rs"   => "fn main() {}\n",
    ".go"   => "package main\n\nfunc main() {}\n",
    ".java" => "class Main { public static void main(String[] a) {} }\n",
    ".hs"   => "main :: IO ()\nmain = return ()\n",
    ".kt"   => "fun main() {}\n",
    ".php"  => "<?php\n",
)

const DEFAULT_PATTERN       = raw"^day[ _\-]?0*(\d{1,2})(?:[ _\-][^.]*)?\.[A-Za-z0-9]+$"
const DEFAULT_INPUT_PATTERN = raw"^(?:day|input)?[ _\-]?0*(\d{1,2})(?:\.(?:txt|in|input|dat))?$"
const SKIP_DIRS = Set([".git", "node_modules", "target", ".venv", "venv", "__pycache__", "build", "dist"])

const SIGNAL_NAMES = Dict(1 => "SIGHUP", 2 => "SIGINT", 4 => "SIGILL", 6 => "SIGABRT", 8 => "SIGFPE",
                          9 => "SIGKILL", 11 => "SIGSEGV", 13 => "SIGPIPE", 15 => "SIGTERM",
                          (Sys.isbsd() ? 10 : 7) => "SIGBUS")
signame(n) = haskey(SIGNAL_NAMES, n) ? "$n, $(SIGNAL_NAMES[n])" : string(n)

# ---------------------------------------------------------------- arguments

const FLAGS = Set(["save-answers", "stdin", "no-baseline"])
const VALUE_OPTIONS = Set(["name", "answers", "out", "inputs", "input-as", "input-pattern",
                           "cmd", "ext", "days", "timeout", "pattern"])

function parse_args(args)
    positional = String[]
    opts = Dict{String,String}()
    i = 1
    while i <= length(args)
        a = args[i]
        if startswith(a, "--")
            key = a[3:end]
            if key in FLAGS
                opts[key] = "true"
                i += 1
            elseif key in VALUE_OPTIONS
                i < length(args) || error("$a needs a value")
                opts[key] = args[i+1]
                i += 2
            else
                error("unknown option $a (the options are listed at the top of this file)")
            end
        else
            push!(positional, a)
            i += 1
        end
    end
    return positional, opts
end

function parse_days(s)
    days = Int[]
    for part in split(s, ",")
        part = strip(part)
        isempty(part) && continue
        if occursin("-", part)
            a, b = parse.(Int, strip.(split(part, "-")))
            append!(days, a:b)
        else
            push!(days, parse(Int, part))
        end
    end
    return days
end

function parse_exts(s)
    exts = Set{String}()
    for e in split(s, ",")
        e = lowercase(strip(e))
        isempty(e) && continue
        push!(exts, startswith(e, ".") ? e : "." * e)
    end
    return exts
end

# ---------------------------------------------------------------- CSV helpers

csvfield(s) = occursin(r"[\",\n]", s) ? "\"" * replace(s, "\"" => "\"\"") * "\"" : s
csvline(fields) = join(csvfield.(string.(fields)), ",")

function csvsplit(line)
    fields = String[]
    cur = IOBuffer()
    inquotes = false
    i = 1
    chars = collect(line)
    while i <= length(chars)
        c = chars[i]
        if inquotes
            if c == '"' && i < length(chars) && chars[i+1] == '"'
                write(cur, '"'); i += 1
            elseif c == '"'
                inquotes = false
            else
                write(cur, c)
            end
        elseif c == '"'
            inquotes = true
        elseif c == ','
            push!(fields, String(take!(cur)))
        else
            write(cur, c)
        end
        i += 1
    end
    push!(fields, String(take!(cur)))
    return fields
end

function read_answers(path)
    answers = Dict{Int,Tuple{String,String}}()
    isfile(path) || return answers
    for line in readlines(path)[2:end]
        isempty(strip(line)) && continue
        f = csvsplit(line)
        day = tryparse(Int, strip(f[1]))
        day === nothing && continue
        answers[day] = (get(f, 2, ""), get(f, 3, ""))
    end
    return answers
end

# ---------------------------------------------------------------- results file: one row per person

const FRONT = ["Name", "Folder", "Language", "Run at", "Total seconds", "Net seconds",
               "Startup seconds", "Parts correct", "Failed days"]
const PER_DAY = ["time", "net", "part 1", "part 2", "result"]
const PER_DAY_COLUMN = r"^Day (\d+) (?:time|net|part 1|part 2|result)$"

function read_results(path)
    isfile(path) || return String[], Dict{String,String}[]
    lines = filter(l -> !isempty(strip(l)), readlines(path))
    isempty(lines) && return String[], Dict{String,String}[]
    header = csvsplit(lstrip(lines[1], '﻿'))       # Excel adds an invisible marker when it saves
    people = [Dict{String,String}(zip(header, csvsplit(l))) for l in lines[2:end]]
    return header, people
end

function write_results(path, people, oldheader)
    days = Set{Int}()
    for p in people, k in keys(p)
        m = match(PER_DAY_COLUMN, k)
        m === nothing || push!(days, parse(Int, m[1]))
    end
    columns = copy(FRONT)
    for d in sort(collect(days)), c in PER_DAY
        push!(columns, "Day $d $c")
    end
    for c in oldheader                 # keep columns added by hand, in their original order
        c in columns || push!(columns, c)
    end
    open(path, "w") do io
        println(io, csvline(columns))
        for p in people
            println(io, csvline([get(p, c, "") for c in columns]))
        end
    end
end

# one short description per day, e.g. "both correct", "part 1 correct, part 2 wrong", "timeout"
function result_text(status, ok1, ok2)
    status == "ok" || return status
    ok1 == "yes" && ok2 == "yes" && return "both correct"
    ok1 == "no" && ok2 == "no" && return "both wrong"
    word = Dict("yes" => "correct", "no" => "wrong", "missing" => "not printed")
    parts = ["part $i " * word[ok] for (i, ok) in ((1, ok1), (2, ok2)) if ok != ""]
    return isempty(parts) ? "not checked" : join(parts, ", ")
end

count_correct(text) = text == "both correct" ? 2 : length(findall("correct", text))

# did the day run and print answers (right or wrong)? Anything else is a failure.
ran_ok(text) = text in ("both correct", "both wrong", "not checked") || startswith(text, "part ")

# answers are compared ignoring spaces, quotes and brackets, so "(10185, 13797)" matches "10185,13797"
normalise(s) = replace(lowercase(s), r"[\s\"'()\[\]{}]" => "")

# ---------------------------------------------------------------- finding scripts and inputs

function find_scripts(folder, pattern, anyext, exts)
    candidates = Dict{Int,Vector{String}}()
    for name in sort(readdir(folder))
        path = joinpath(folder, name)
        isfile(path) || continue
        m = match(pattern, name)
        m === nothing && continue
        ext = lowercase(splitext(name)[2])
        if exts !== nothing
            ext in exts || continue                # --ext given: only those
        elseif anyext
            ext in NOT_CODE && continue            # --cmd given: anything that looks like code
        else
            haskey(RUNNERS, ext) || continue       # otherwise: only what we know how to run
        end
        push!(get!(candidates, parse(Int, m[1]), String[]), path)
    end
    rank(p) = (haskey(LANGUAGES, lowercase(splitext(p)[2])) ? 0 : 1, basename(p))
    found = Dict{Int,String}()
    for (day, paths) in candidates                 # prefer a known language, then alphabetical
        found[day] = first(sort(paths; by = rank))
    end
    return found
end

function list_files(folder, depth = 0)
    out = Tuple{String,Int}[]
    for name in readdir(folder)
        path = joinpath(folder, name)
        if isdir(path)
            if !islink(path) && depth < 3 && !(name in SKIP_DIRS) && !startswith(name, ".")
                append!(out, list_files(path, depth + 1))
            end
        elseif isfile(path)
            push!(out, (path, depth))
        end
    end
    return out
end

# day => input file, preferring files nearer the top of the folder
function find_inputs(folder, pattern)
    best = Dict{Int,Tuple{Int,Int,String}}()
    for (path, depth) in list_files(folder)
        name = basename(path)
        m = match(pattern, name)
        m === nothing && continue
        occursin(r"sample|test|example|demo"i, name) && continue
        splitext(name)[2] == "" && Sys.isexecutable(path) && continue   # a compiled program called day01
        day = tryparse(Int, m[1])
        day === nothing && continue
        key = (depth, length(name), path)
        if !haskey(best, day) || key < best[day]
            best[day] = key
        end
    end
    return Dict(day => k[3] for (day, k) in best)
end

# a temporary copy of FOLDER to run in, so the original is never changed
function scratch_copy(folder)
    base = mktempdir()                             # removed automatically when the script ends
    name = basename(folder)
    work = joinpath(base, isempty(name) ? "code" : name)
    mkpath(work)
    for entry in readdir(folder)
        src, dst = joinpath(folder, entry), joinpath(work, entry)
        if entry == ".git"
            continue
        elseif entry in ("node_modules", ".venv", "venv") && isdir(src)
            symlink(src, dst)                      # large, and only read: link instead of copying
        else
            cp(src, dst; follow_symlinks = false)
        end
    end
    return work
end

fill_day(t, day) = replace(replace(t, "{day2}" => lpad(day, 2, '0')), "{day}" => string(day))

# copies your input for DAY into the scratch folder; returns (path, message)
function place_input(day, myinputs, theirinputs, workdir, input_as)
    src = get(myinputs, day, nothing)
    src === nothing && return nothing, "you have no input for day $day, so it ran on its own input"
    targets = if input_as !== nothing
        [normpath(joinpath(workdir, fill_day(t, day))) for t in input_as]
    elseif haskey(theirinputs, day)
        [theirinputs[day]]
    else
        [joinpath(workdir, basename(src))]
    end
    for t in targets
        mkpath(dirname(t))
        cp(src, t; force = true)
    end
    msg = ""
    if input_as === nothing && !haskey(theirinputs, day)
        msg = "found no input file of its own, so yours was copied in as $(basename(src)); " *
              "use --input-as if its code reads a different name"
    end
    return targets[1], msg
end

# ---------------------------------------------------------------- running scripts

shellquote(s) = "'" * replace(s, "'" => "'\\''") * "'"

function fill_placeholders(s, vars, quotefn = identity)
    for (k, v) in vars
        s = replace(s, k => quotefn(v))
    end
    return s
end

placeholders(file, day, input, bindir) = [
    "{file}"  => file,
    "{dir}"   => dirname(file),
    "{day2}"  => lpad(day, 2, '0'),
    "{day}"   => string(day),
    "{input}" => something(input, ""),
    "{bin}"   => joinpath(bindir, "day" * lpad(day, 2, '0')),
]

const SHELL_SYNTAX = r"&&|\|\||[|;<>`$]"

function command_for(template, vars)
    words = Base.shell_split(template)
    if !isempty(words) && words[1] in ("sh", "bash", "zsh") && "-c" in words
        return Cmd([fill_placeholders(w, vars) for w in words])     # already wrapped in a shell by hand
    elseif occursin(SHELL_SYNTAX, template)
        return Cmd(["sh", "-c", fill_placeholders(template, vars, shellquote)])
    else
        return Cmd([fill_placeholders(w, vars) for w in words])
    end
end

const RUNNING = Ref{Any}(nothing)      # the script running now, so Ctrl-C can stop it too

# sends SIG to the script and everything it started (they share a process group)
function signal_group(p, pid, sig)
    if pid > 0
        ccall(:kill, Cint, (Cint, Cint), -pid, sig)      # harmless if they have all exited
    elseif process_running(p)
        kill(p)
    end
    return nothing
end

function run_script(cmd, dir, limit, stdin_path)
    out, err = IOBuffer(), IOBuffer()
    detach = !Sys.iswindows()          # own process group, so a timeout can stop everything it started
    c = Cmd(cmd; dir = dir, detach = detach)
    piped = stdin_path === nothing ? pipeline(c; stdout = out, stderr = err) :
                                     pipeline(c; stdin = stdin_path, stdout = out, stderr = err)
    t0 = time()
    p = try
        run(piped; wait = false)
    catch e
        return "", sprint(showerror, e), 0.0, "could not start", ""
    end
    pid = 0
    if detach
        try
            pid = getpid(p)
        catch
        end
    end
    RUNNING[] = (p, pid)

    finished, timedout, leftover, exited_at = Ref(false), Ref(false), Ref(false), Ref(0.0)
    timer = Timer(limit) do _
        (finished[] || process_exited(p)) && return
        timedout[] = true
        signal_group(p, pid, 15)                   # ask politely, then insist
        sleep(2)
        finished[] || signal_group(p, pid, 9)
    end
    # if the script exits but something it started keeps its output open, stop that too
    @async begin
        while !process_exited(p) && !finished[]
            sleep(0.01)
        end
        exited_at[] = time()
        sleep(1)
        if !finished[]
            leftover[] = true
            signal_group(p, pid, 9)
        end
    end

    try
        wait(p)
    catch
        signal_group(p, pid, 9)
        rethrow()
    finally
        finished[] = true
        close(timer)
        RUNNING[] = nothing
    end
    elapsed = leftover[] ? exited_at[] - t0 : time() - t0
    signal_group(p, pid, 9)                        # tidy up anything it left running in the background

    status = if timedout[]
        "timeout"
    elseif p.termsignal != 0
        "crashed (signal $(signame(p.termsignal)))"
    elseif p.exitcode != 0
        code = p.exitcode
        128 < code <= 192 ? "error (exit $code, probably signal $(signame(code - 128)))" : "error (exit $code)"
    else
        "ok"
    end
    note = leftover[] ? "it left a background process running, which was stopped" : ""
    return String(take!(out)), String(take!(err)), elapsed, status, note
end

# times an empty program run the same way; nothing if it doesn't run cleanly
function measure_startup(template, ext, use_stdin, limit)
    dir = mktempdir()
    file = joinpath(dir, "Day00" * ext)
    write(file, get(EMPTY_PROGRAM, ext, ""))
    input = joinpath(dir, "input.txt")
    write(input, "")
    vars = placeholders(file, 0, input, dir)
    best = Inf
    for _ in 1:3
        _, _, secs, status, _ = run_script(command_for(template, vars), dir, min(limit, 120.0),
                                           use_stdin ? input : nothing)
        status == "ok" || return nothing
        best = min(best, secs)
    end
    return best
end

# the most useful line of an error message
function error_note(err)
    lines = [String(strip(l)) for l in split(err, '\n') if !isempty(strip(l))]
    isempty(lines) && return ""
    line = if startswith(lines[1], "Traceback")
        lines[end]                                 # Python puts the actual error last
    else
        i = findfirst(l -> occursin(r"error|exception|panic|fatal"i, l), lines)
        i === nothing ? lines[end] : lines[i]
    end
    return length(line) > 200 ? first(line, 199) * "…" : line
end

# ---------------------------------------------------------------- reading answers from the output

const SAMPLE_WORDS  = r"\b(?:sample|samples|test|tests|testing|example|examples|demo|toy)\b"i
const TIMING_WORDS  = r"\b(?:time|times|took|elapsed|duration|runtime|ms|µs|μs|us|ns|secs?|seconds)\b"i
const ANSWER_WORDS  = r"\b(?:answer|result|solution|value)\b"i
const NEXT_PART     = r"[\s,;|/]*\b(?:(?:part|pt)\s*(?:\d|one|two)\b|p\s*\d\s*[:=]).*$"i
const TIMING_TAIL   = r"(?:\s+|\s*[(\[]\s*|\s*[,;]\s*)(?:took|time|elapsed|runtime|in|after)?\s*[:=]?\s*\d+(?:\.\d+)?\s*(?:ns|µs|μs|us|ms|s|sec|secs|seconds|min)\s*[)\]]?\s*$"i
const SAMPLE_TAIL   = r"\s*[(\[][^)\]]*\b(?:sample|test|example|demo)\b[^)\]]*[)\]]\s*$"i

# drops a second part on the same line, a timing or "(sample)" after the answer, and a full stop
function clean_answer(v)
    v = replace(v, NEXT_PART => "")
    v = replace(v, r"(?<=\S)\.\s*$" => "")
    for tail in (TIMING_TAIL, SAMPLE_TAIL, TIMING_TAIL)
        m = match(tail, v)
        if m !== nothing && m.offset > 1
            v = v[1:prevind(v, m.offset)]
        end
    end
    return String(rstrip(v))
end

# finds the last line like "Part 1: 123", "part 1 answer = 123", "Part one: 123" or "P1: 123",
# preferring lines that aren't about the sample input
function find_answer(output, part)
    num = part == 1 ? "(?:1|one)" : "(?:2|two)"
    pattern = Regex("\\b(?:part|pt|p|answer|ans)\\s*$num\\b([^:=\\n]*)[:=]\\s*(.*\\S)", "i")
    real, sample = "", ""
    for line in split(output, '\n')
        m = match(pattern, line)
        m === nothing && continue
        label = m[1]
        occursin(TIMING_WORDS, label) && !occursin(ANSWER_WORDS, label) && continue   # "Part 1 time: 0.4 s"
        raw = String(m[2])
        value = clean_answer(raw)
        isempty(value) && continue
        context = line[1:prevind(line, m.offset)] * label * raw[ncodeunits(value)+1:end]
        if occursin(SAMPLE_WORDS, context)
            sample = value
        else
            real = value
        end
    end
    return isempty(real) ? sample : real
end

# a script that prints just one or two bare lines: take them as part 1 and part 2
function unlabelled_answers(output)
    lines = [String(strip(l)) for l in split(output, '\n') if !isempty(strip(l))]
    1 <= length(lines) <= 2 || return "", ""
    any(l -> occursin(r"[:=]", l), lines) && return "", ""
    return lines[1], length(lines) == 2 ? lines[2] : ""
end

# ---------------------------------------------------------------- main

row(day; file = "", language = "", secs = 0.0, net = nothing, status = "", p1 = "", p2 = "",
    ok1 = "", ok2 = "", note = "") =
    (day = day, file = file, language = language, secs = secs, net = net, status = status,
     p1 = p1, p2 = p2, ok1 = ok1, ok2 = ok2, note = note)

# "yes", "no", "missing" (not printed) or "" (no saved answer to check against)
function check(printed, saved)
    saved == "" && return ""
    printed == "" && return "missing"
    return normalise(printed) == normalise(saved) ? "yes" : "no"
end

function main(args)
    positional, opts = parse_args(args)
    length(positional) == 1 || error("give exactly one folder, e.g. julia Check.jl /path/to/2026")
    folder = String(rstrip(abspath(expanduser(positional[1])), '/'))
    isdir(folder) || error("not a folder: $folder")

    name        = get(opts, "name", "")
    answersfile = abspath(expanduser(get(opts, "answers", joinpath(@__DIR__, "answers.csv"))))
    outfile     = abspath(expanduser(get(opts, "out", joinpath(@__DIR__, "results.csv"))))
    limit       = parse(Float64, get(opts, "timeout", "300"))
    pattern     = Regex(get(opts, "pattern", DEFAULT_PATTERN), "i")
    inpattern   = Regex(get(opts, "input-pattern", DEFAULT_INPUT_PATTERN), "i")
    saving      = haskey(opts, "save-answers")
    use_stdin   = haskey(opts, "stdin")
    baseline    = !haskey(opts, "no-baseline")
    exts        = haskey(opts, "ext") ? parse_exts(opts["ext"]) : nothing
    input_as    = haskey(opts, "input-as") ?
                  [String(strip(s)) for s in split(opts["input-as"], ",") if !isempty(strip(s))] : nothing
    inputsdir   = haskey(opts, "inputs") ? String(rstrip(abspath(expanduser(opts["inputs"])), '/')) : nothing
    input_as !== nothing && inputsdir === nothing && error("--input-as only works together with --inputs")

    # with --inputs, run a temporary copy of the folder with your inputs swapped in
    workdir = folder
    myinputs = nothing
    theirinputs = Dict{Int,String}()
    if inputsdir !== nothing
        isdir(inputsdir) || error("not a folder: $inputsdir")
        myinputs = find_inputs(inputsdir, inpattern)
        isempty(myinputs) && error("no input files found in $inputsdir (see --input-pattern)")
        workdir = scratch_copy(folder)
        theirinputs = find_inputs(workdir, inpattern)
        println("Running a temporary copy of $folder, with your inputs from $inputsdir\n")
    end

    scripts = find_scripts(workdir, pattern, haskey(opts, "cmd"), exts)
    localinputs = myinputs === nothing ? find_inputs(workdir, inpattern) : Dict{Int,String}()
    days = haskey(opts, "days") ? parse_days(opts["days"]) : sort(collect(keys(scripts)))
    known = read_answers(answersfile)
    bindir = mktempdir()
    startups = Dict{Tuple{String,String},Union{Nothing,Float64}}()
    startup_used = Dict{String,Float64}()
    changes = String[]
    shown_input = false

    rows = []
    for day in days
        if !haskey(scripts, day)
            println("Day $(lpad(day, 2)): no file found")
            push!(rows, row(day; status = "missing"))
            continue
        end
        file = scripts[day]
        ext = lowercase(splitext(file)[2])
        language = get(LANGUAGES, ext, ext)
        template = get(opts, "cmd", get(RUNNERS, ext, ""))
        notes = String[]

        # the day's input file
        need_input = use_stdin || occursin("{input}", template)
        input = nothing
        if myinputs !== nothing
            input, msg = place_input(day, myinputs, theirinputs, workdir, input_as)
            msg == "" || push!(notes, msg)
            if input !== nothing && !shown_input
                println("Your day $day input goes in as $(relpath(input, workdir)), and likewise for later days\n")
                shown_input = true
            end
        elseif need_input
            input = get(localinputs, day, nothing)
        end
        if need_input && input === nothing
            println("Day $(lpad(day, 2)): no input file found for it")
            push!(rows, row(day; file = basename(file), language = language, status = "no input file found"))
            continue
        end

        # start-up cost of this language, measured once
        startup = nothing
        if baseline
            key = (template, ext)
            if !haskey(startups, key)
                print("Measuring $language start-up ... ")
                startups[key] = measure_startup(template, ext, use_stdin, limit)
                s = startups[key]
                println(s === nothing ? "couldn't (an empty program didn't run cleanly)" : "$(round(s, digits = 3)) s")
            end
            startup = startups[key]
            startup === nothing || (startup_used[language] = startup)
        end

        print("Day $(lpad(day, 2)): running $(basename(file)) ... ")
        vars = placeholders(file, day, input, bindir)
        out, err, secs, status, runnote = run_script(command_for(template, vars), dirname(file), limit,
                                                     use_stdin ? input : nothing)
        runnote == "" || push!(notes, runnote)

        p1, p2 = find_answer(out, 1), find_answer(out, 2)
        if status == "ok" && p1 == "" && p2 == ""
            p1, p2 = unlabelled_answers(out)
            if p1 == ""
                status = "no answers found in output"
                printed = [strip(l) for l in split(out, '\n') if !isempty(strip(l))]
                push!(notes, isempty(printed) ? "it printed nothing" : "first line it printed: $(first(printed))")
            else
                push!(notes, "no labelled answers, so its only line(s) of output were used")
            end
        end

        # with --save-answers, this run's answers become the correct ones before checking
        if saving && status == "ok"
            old1, old2 = get(known, day, ("", ""))
            for (i, old, new) in ((1, old1, p1), (2, old2, p2))
                if old != "" && new != "" && normalise(old) != normalise(new)
                    push!(changes, "Day $day part $i: saved answer changed from $old to $new")
                end
            end
            known[day] = (p1 == "" ? old1 : p1, p2 == "" ? old2 : p2)
        end

        ok1 = ok2 = ""
        if status == "ok" && haskey(known, day)
            ok1, ok2 = check(p1, known[day][1]), check(p2, known[day][2])
        end
        if status != "ok"
            message = error_note(err)
            message == "" || push!(notes, message)
        end

        net = (startup === nothing || secs == 0) ? nothing : max(secs - startup, 0.0)
        println("$(round(secs, digits = 2)) s, $status")
        for n in notes
            println("        ", n)
        end
        push!(rows, row(day; file = basename(file), language = language, secs = secs, net = net,
                        status = status, p1 = p1, p2 = p2, ok1 = ok1, ok2 = ok2, note = join(notes, "; ")))
    end

    # results file: one row per person, updated in place if they've been run before
    header, people = read_results(outfile)
    same_person(p) = name != "" ? get(p, "Name", "") == name :
                                  get(p, "Name", "") == "" && get(p, "Folder", "") == folder
    k = findfirst(same_person, people)
    person = k === nothing ? Dict{String,String}() : people[k]

    person["Name"] = name
    person["Folder"] = folder
    person["Language"] = join(unique([r.language for r in rows if r.language != ""]), "/")
    person["Run at"] = Dates.format(Dates.now(), "yyyy-mm-dd HH:MM")
    person["Startup seconds"] = join(["$l $(round(s, digits = 3))" for (l, s) in sort(collect(startup_used))], ", ")
    for r in rows
        person["Day $(r.day) time"]   = r.secs > 0 ? string(round(r.secs, digits = 3)) : ""
        person["Day $(r.day) net"]    = r.net === nothing ? "" : string(round(r.net, digits = 3))
        person["Day $(r.day) part 1"] = r.p1
        person["Day $(r.day) part 2"] = r.p2
        person["Day $(r.day) result"] = result_text(r.status, r.ok1, r.ok2)
    end

    # totals cover every day in the row, including days kept from an earlier run,
    # but times only count for days that ran and printed answers
    rowdays = Int[]
    for c in keys(person)
        m = match(PER_DAY_COLUMN, c)
        m === nothing || push!(rowdays, parse(Int, m[1]))
    end
    rowdays = sort(unique(rowdays))
    good, failed = Int[], String[]
    for d in rowdays
        res = get(person, "Day $d result", "")
        if ran_ok(res)
            push!(good, d)
        elseif res != ""
            push!(failed, "$d ($res)")
        end
    end
    seconds(c) = tryparse(Float64, get(person, c, ""))
    times = [seconds("Day $d time") for d in good]
    nets = [seconds("Day $d net") for d in good]
    person["Total seconds"] = string(round(sum(something.(times, 0.0); init = 0.0), digits = 3))
    person["Net seconds"] = all(isnothing, nets) ? "" : string(round(sum(something.(nets, 0.0); init = 0.0), digits = 3))
    person["Parts correct"] = string(sum((count_correct(get(person, "Day $d result", "")) for d in rowdays); init = 0))
    person["Failed days"] = join(failed, ", ")

    if k === nothing
        push!(people, person)
    else
        people[k] = person
    end
    write_results(outfile, people, header)

    if saving
        open(answersfile, "w") do io
            println(io, "Day,Part 1,Part 2")
            for day in sort(collect(keys(known)))
                println(io, csvline([day, known[day]...]))
            end
        end
    end

    # summary table
    println()
    tableheader = ["Day", "Seconds", "Net", "Status", "Part 1", "Part 2", "P1 ok", "P2 ok"]
    table = [[string(r.day), r.secs > 0 ? string(round(r.secs, digits = 2)) : "",
              r.net === nothing ? "" : string(round(r.net, digits = 2)),
              r.status, r.p1, r.p2, r.ok1, r.ok2] for r in rows]
    widths = [maximum(length.([tableheader[c]; [t[c] for t in table]])) for c in eachindex(tableheader)]
    widths = min.(widths, 30)
    clip(s, w) = length(s) > w ? first(s, w - 1) * "…" : s
    println(join([rpad(tableheader[c], widths[c]) for c in eachindex(tableheader)], "  "))
    println(join(["-"^widths[c] for c in eachindex(tableheader)], "  "))
    for t in table
        println(join([rpad(clip(t[c], widths[c]), widths[c]) for c in eachindex(tableheader)], "  "))
    end
    total = sum((r.secs for r in rows); init = 0.0)
    oktotal = sum((r.secs for r in rows if r.status == "ok"); init = 0.0)
    println("\nTotal time: $(round(total, digits = 2)) s ($(round(oktotal, digits = 2)) s on days that ran OK)")
    isempty(startup_used) || println("Start-up per run: ", person["Startup seconds"], " s")
    println("Results written to $outfile (one row per person)")
    if saving
        println("Answers saved to $answersfile")
        for c in changes
            println("  Note: ", c)
        end
    end
end

# Ctrl-C: stop the script that's running (it's in its own process group, so it won't get it otherwise)
Base.exit_on_sigint(false)
atexit() do
    r = RUNNING[]
    r === nothing || signal_group(r[1], r[2], 9)
end
try
    main(ARGS)
catch e
    if e isa InterruptException
        println("\nStopped.")
        exit(130)
    end
    rethrow()
end