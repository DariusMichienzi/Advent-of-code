const boarders = (CartesianIndex(-1,0),CartesianIndex(0,1),CartesianIndex(1,0),CartesianIndex(0,-1)) #top,right,bottom,left

function SetLink!(links, i, k, v)
    if links[i,k] != -1
        return links[i,k] == v
    end
    links[i,k] = v
    links[i+boarders[k], mod1(k+2,4)] = v
    return true
end

function ChainEnd(links, start, seen)
    prev = start
    cur = start
    n = 1
    while true
        seen[cur] = true
        nxt = nothing
        for k in 1:4
            if links[cur,k] == 1 && cur+boarders[k] != prev
                nxt = cur+boarders[k]
                break
            end
        end
        if nxt === nothing || nxt == start
            return cur, n
        end
        prev, cur = cur, nxt
        n += 1
    end
end

function Deduce!(links, traces, total)
    changed = true
    while changed
        changed = false
        for i in traces
            on = count(==(1), view(links, i, :))
            unknown = count(==(-1), view(links, i, :))
            if on > 2 || on + unknown < 2
                return false
            end
            if unknown > 0 && (on == 2 || on + unknown == 2)
                v = on == 2 ? 0 : 1
                for k in 1:4
                    if links[i,k] == -1
                        SetLink!(links, i, k, v)
                    end
                end
                changed = true
            end
        end
        seen = falses(size(links, 1), size(links, 2))
        for i in traces
            if count(==(1), view(links, i, :)) == 1 && !seen[i]
                other, n = ChainEnd(links, i, seen)
                for k in 1:4
                    if i+boarders[k] == other && links[i,k] == -1 && n < total
                        SetLink!(links, i, k, 0)
                        changed = true
                    end
                end
            end
        end

        for i in traces
            if count(==(1), view(links, i, :)) == 2 && !seen[i]
                _, n = ChainEnd(links, i, seen)
                if n < total
                    return false
                end
            end
        end
    end
    return true
end

function Connected(links, traces, total)
    reached = falses(size(links, 1), size(links, 2))
    queue = [traces[1]]
    reached[traces[1]] = true
    n = 1
    while length(queue) != 0
        test = popfirst!(queue)
        for k in 1:4
            if links[test,k] != 0 && !reached[test+boarders[k]]
                reached[test+boarders[k]] = true
                push!(queue, test+boarders[k])
                n += 1
            end
        end
    end
    return n == total
end

function Solve(links, traces, total)
    if !Deduce!(links, traces, total) || !Connected(links, traces, total)
        return nothing
    end

    pick = nothing
    best = 9
    for i in traces
        unknown = count(==(-1), view(links, i, :))
        if unknown > 0
            score = count(==(1), view(links, i, :)) == 1 ? unknown : unknown + 4
            if score < best
                best = score
                pick = (i, findfirst(==(-1), links[i,:]))
            end
        end
    end
    if pick === nothing
        return links
    end
    for v in [1, 0]
        trial = copy(links)
        SetLink!(trial, pick[1], pick[2], v)
        result = Solve(trial, traces, total)
        if result !== nothing
            return result
        end
    end
    return nothing
end

function main(file)

    data = permutedims(stack(readlines(file)))

    mat = copy(data)

    top = Dict{Char,Vector{Char}}('#'=>['|','J','L'],'.'=>[],'|'=>['-','F','7'],'-'=>['|','J','L'],'F'=>['-','F','7'],'7'=>['-','F','7'],'L'=>['|','J','L'],'J'=>['|','J','L'])
    right = Dict{Char,Vector{Char}}('#'=>['-','F','L'],'.'=>[],'|'=>['-','F','L'],'-'=>['|','J','7'],'F'=>['-','F','L',],'7'=>['|','J','7'],'L'=>['-','F','L'],'J'=>['|','J','7'])
    bottom = Dict{Char,Vector{Char}}('#'=>['|','F','7'],'.'=>[],'|'=>['-','L','J'],'-'=>['|','F','7'],'F'=>['|','F','7'],'7'=>['|','F','7'],'L'=>['-','L','J'],'J'=>['-','L','J'])
    left   = Dict{Char,Vector{Char}}('#'=>['-','7','J'],'.'=>[],'|'=>['-','7','J'],'-'=>['|','F','L'],'F'=>['|','F','L'],'7'=>['-','7','J'],'L'=>['|','F','L'],'J'=>['-','7','J'])

    times = Dict('.'=>0,'#'=>0,'|'=>2,'-'=>3,'F'=>5,'7'=>7,'L'=>11,'J'=>13)

    P = [top,right,bottom,left]
    changed = true
    while changed
        changed = false
        for i in CartesianIndices(mat)
            mat[i] == '.' || continue
            possible = ['.','|','-','F','J','L','7']
            for k in eachindex(boarders)
                excluded = P[k][get(mat,i+boarders[k],'#')]
                filter!(x -> !(x in excluded), possible)
            end
            if length(possible) == 2
                mat[i] = possible[2]
                changed = true
            end
        end
    end

    ans1 = sum((1 + (i[1]-1) + (i[2]-1)*1000) * times[mat[i]] for i in CartesianIndices(mat))
    println("Part 1 answer: $ans1")

    #part 2
    #not very proud of this but it works
    conn = Dict('|'=>[1,3],'-'=>[2,4],'F'=>[2,3],'7'=>[3,4],'L'=>[1,2],'J'=>[1,4]) # which boarders each shape joins

    traces = findall(x->x!='#',data)
    total = length(traces)

    links = fill(0,size(data)...,4)
    for i in traces, k in 1:4
        if get(data,i+boarders[k],'#') != '#'
            links[i,k] = -1
        end
    end


    for i in traces
        if data[i] in keys(conn)
            for k in 1:4
                SetLink!(links, i, k, k in conn[data[i]] ? 1 : 0)
            end
        end
    end


    sol = Solve(copy(links), traces, total)

    shape = Dict(v => k for (k, v) in conn)
    ans2 = 0
    for i in traces
        ans2 += (1 + (i[1]-1) + (i[2]-1)*1000) * times[shape[findall(==(1), sol[i,:])]]
    end
    println("Part 2 answer: $ans2")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day09.txt") : ARGS[1])