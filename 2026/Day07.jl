using LinearAlgebra

const Rule = Union{Tuple{Symbol,Int,Int}, Tuple{Symbol,String,Int,Int}, Tuple{Symbol,String,String}}

function locate(name, rules, mem = Dict{String,Tuple{Int,Int}}())

    if name in keys(mem)
        return mem[name]
    end

    rule = rules[name]
    if rule[1] == :abs
        _, x, y = rule
        pos = (x, y)

    elseif rule[1] == :offset
        _, ref, dx, dy = rule
        x, y = locate(ref, rules, mem)
        pos = (x + dx, y + dy)

    elseif rule[1] == :mid
        _, a, b = rule
        (x1, y1) = locate(a, rules, mem)
        (x2, y2) = locate(b, rules, mem)
        pos = ((x1 + x2) ÷ 2, (y1 + y2) ÷ 2)
    end

    mem[name] = pos
    return pos
end

function main(file)
    data = readlines(file)

    ABS = r"^(?<name>[A-Z]+) is at (?<x>[+-]?\d+),(?<y>[+-]?\d+)$"
    OFF = r"^(?<name>[A-Z]+) is (?<dx>[+-]?\d+),(?<dy>[+-]?\d+) from (?<ref>[A-Z]+)$"
    MID = r"^(?<name>[A-Z]+) is between (?<a>[A-Z]+) and (?<b>[A-Z]+)$"

    rules = Dict{String,Rule}()
    for line in data
        if (m = match(ABS, line)) !== nothing
            rules[m[:name]] = (:abs, parse(Int, m[:x]), parse(Int, m[:y]))
        elseif (m = match(OFF, line)) !== nothing
            rules[m[:name]] = (:offset, String(m[:ref]), parse(Int, m[:dx]), parse(Int, m[:dy]))
        elseif (m = match(MID, line))!== nothing
            rules[m[:name]] = (:mid, String(m[:a]), String(m[:b]))
        end
    end

    ans1 = locate("SHOVEL", rules)
    println("Part 1 answer: $ans1")

    #part 2

    idx = Dict{String,Int}()
    col(n) = get!(idx, String(n), length(idx) + 1)

    eqs = Tuple{Vector{Pair{Int,Int}},Int,Int}[]
    for line in data
        if (m = match(ABS, line)) !== nothing
            push!(eqs, ([col(m[:name]) => 1], parse(Int, m[:x]), parse(Int, m[:y])))
        elseif (m = match(OFF, line)) !== nothing
            push!(eqs, ([col(m[:name]) => 1, col(m[:ref]) => -1],
                        parse(Int, m[:dx]), parse(Int, m[:dy])))
        elseif (m = match(MID, line)) !== nothing
            push!(eqs, ([col(m[:name]) => 2, col(m[:a]) => -1, col(m[:b]) => -1], 0, 0))

        end
    end

    A  = zeros(length(eqs), length(idx))
    bx = zeros(length(eqs))
    by = zeros(length(eqs))

    for (i, (coeffs, x, y)) in enumerate(eqs)
        for (j, c) in coeffs
            A[i, j] += c
        end
        bx[i], by[i] = x, y
    end

    F = qr(A, ColumnNorm())
    X = F \ bx
    Y = F \ by

    t = idx["X"]

    ans2 = tuple(round(Int, X[t]),round(Int, Y[t]))
    println("Part 2 answer: $ans2")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day07.txt") : ARGS[1])