const boarders = (CartesianIndex(-1,0),CartesianIndex(0,1),CartesianIndex(1,0),CartesianIndex(0,-1))

function shelterdist(grid)
    memory = fill(0, size(grid))
    for i in findall(x -> x == '#', grid)
        memory[i] = -1
    end
    tests = findall(x -> x == 'S', grid)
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
    return memory .- 1
end

function steps(grid, start)
    dist = shelterdist(grid)
    h(state) = maximum(dist[p] for p in state)
    memory = Dict(start => 0)
    f = h(start)
    tests = Dict(f => [start])
    while length(tests) != 0
        if !haskey(tests, f)
            f += 1
            continue
        end
        current = pop!(tests[f])
        if isempty(tests[f])
            delete!(tests, f)
        end
        if memory[current] + h(current) < f
            continue
        end
        if all(grid[p] == 'S' for p in current)
            return memory[current]
        end
        for d in boarders
            moved = map(p -> get(grid, p + d, '#') == '#' ? p : p + d, current)
            if !haskey(memory, moved) || memory[moved] > memory[current] + 1
                memory[moved] = memory[current] + 1
                push!(get!(() -> typeof(start)[], tests, memory[moved] + h(moved)), moved)
            end
        end
    end
    return nothing
end

function main(file)
    lines = readlines(file)

    regions = Matrix{Char}[]                   # one grid per region
    robots = Vector{CartesianIndex{2}}[]       # the robots' positions, one list per region
    shelters = Vector{CartesianIndex{2}}[]     # the shelters' positions, one list per region
    block = String[]
    for line in [lines; ""]
        if line == ""
            if !isempty(block)
                grid = permutedims(stack(collect.(block)))
                push!(regions, grid)
                push!(robots, findall(x -> x == '@', grid))
                push!(shelters, findall(x -> x == 'S', grid))
                block = String[]
            end
        else
            push!(block, line)
        end
    end

    dists = [shelterdist(regions[k]) for k in eachindex(regions)]
    ans1 = prod(sum(dists[k][r] for r in robots[k]) for k in eachindex(regions))
    println("Part 1 answer: $ans1")

    ans2 = prod(steps(regions[k], Tuple(robots[k])) for k in eachindex(regions))
    println("Part 2 answer: $ans2")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day10.txt") : ARGS[1])