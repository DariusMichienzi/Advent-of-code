const BIG = typemax(Int) ÷ 4
const boarders = (CartesianIndex(-1,0),CartesianIndex(0,1),CartesianIndex(1,0),CartesianIndex(0,-1))

function StepsCross(grid,a,b) #1=top 2=right 3=bottom 4=left
    x,_ = size(grid)
    A = [CartesianIndex(1,(x+1)÷ 2),CartesianIndex((x+1)÷ 2,x),CartesianIndex(x,(x+1)÷ 2),CartesianIndex((x+1)÷ 2,1)]
    tests = [A[a]]
    memory = fill(0, size(grid))
    for i in findall(x -> x == '#', grid)
        memory[i] = -1
    end
    for i in tests
        memory[i] = 1
    end
    while length(tests) != 0
        current = popfirst!(tests)
        for d in boarders
            if get(memory, current + d, -1) == 0
                push!(tests, current + d)
                memory[current + d] = memory[current] + 1
            end
        end
    end
    return memory[A[b]] > 0 ? memory[A[b]] - 1 : BIG    # undo the start's 1; 0 or -1 means not reachable
end

function Doors(names, D, starts)
    memory = Dict(s => 0 for s in starts)
    tests = copy(starts)
    while length(tests) != 0
        current = popfirst!(tests)
        cell, side = current
        options = [((cell, s), D[names[cell]][side, s]) for s in 1:4]
        beyond = cell + boarders[side]
        if checkbounds(Bool, names, beyond)
            push!(options, ((beyond, mod1(side + 2, 4)), 1))
        end
        for (pos, cost) in options
            if cost < BIG && (!haskey(memory, pos) || memory[pos] > memory[current] + cost)
                memory[pos] = memory[current] + cost
                push!(tests, pos)
            end
        end
    end
    return memory
end

function Cross(names, D)
    m, _ = size(names)
    c = (m + 1) ÷ 2
    ports = [(CartesianIndex(1, c), 1), (CartesianIndex(c, m), 2), (CartesianIndex(m, c), 3), (CartesianIndex(c, 1), 4)]
    out = fill(BIG, 4, 4)
    for a in 1:4
        memory = Doors(names, D, [ports[a]])
        for b in 1:4
            out[a, b] = get(memory, ports[b], BIG)
        end
    end
    return out
end

function Workshop(D, recursive)
    names = recursive['T']
    m, _ = size(names)
    memory = Doors(names, D, [(CartesianIndex(r, 1), 4) for r in 1:m])
    return minimum(get(memory, (CartesianIndex(r, m), 2), BIG) for r in 1:m)
end

function main(file)
    data = readlines(file)

    recursive = Dict{Char,Matrix{Char}}()
    mundane   = Dict{Char,Matrix{Char}}()

    room = ' '
    block = String[]
    for line in [data; "Room \"?\":"]
        m = match(r"^Room \"(.)\":", line)
        if m !== nothing
            if !isempty(block)
                n = length(block[1])
                recursive[room] = permutedims(stack(collect.(block[1:n])))
                mundane[room]   = permutedims(stack(collect.(block[n+1:end])))
            end
            room = m[1][1]
            block = String[]
        elseif strip(line) != ""
            push!(block, rstrip(line))
        end
    end

    D = Dict(k => [StepsCross(mundane[k], a, b) for a in 1:4, b in 1:4] for k in keys(mundane))

    for level in 1:8
        Dprev = D
        D = Dict(k => Cross(recursive[k], Dprev) for k in keys(recursive))
    end

    ans1 = Workshop(D, recursive)
    println("Part 1 answer: $ans1")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day12.txt") : ARGS[1])