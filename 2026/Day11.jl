function findPi(acc, data)
    sym = Dict("<"=> isless,">"=> Base.isgreater, "+"=>+, "-"=>-, "acc" => acc)
    for line in data
        sym["acc"] = acc
        sec = [something(tryparse(Int,i), i) for i in split(line," ")]
        if occursin("if",line)
            if sym[sec[6]](acc,sec[7])
                acc  = try sym[sec[2]](sec[1],sym[sec[3]])
                catch
                    sym[sec[2]](sym[sec[1]],sec[3])
                end
            end
        else
            acc  = try sym[sec[2]](sec[1],sym[sec[3]])
            catch
                sym[sec[2]](sym[sec[1]],sec[3])
            end
        end
    end
    return acc
end

function combine(parts)
    change = Dict{Int,Int}()
    for (a, b, n) in parts
        change[a] = get(change, a, 0) + n
        change[b+1] = get(change, b+1, 0) - n
    end
    points = sort(collect(keys(change)))
    out = Tuple{Int,Int,Int}[]
    current = 0
    for k in 1:length(points)-1
        current += change[points[k]]
        if current != 0
            if length(out) > 0 && out[end][3] == current && out[end][2] == points[k] - 1
                out[end] = (out[end][1], points[k+1]-1, current)
            else
                push!(out, (points[k], points[k+1]-1, current))
            end
        end
    end
    return out
end

function main(file)
    data = [i[7:end] for i in readlines(file)]

    ans1 = findPi(2026, data)
    println("Part 1 answer: $ans1")

    # part 2

    BIG = 10^15
    ranges = [(-BIG, BIG, 1)]
    for line in data
        sec = [something(tryparse(Int,i), i) for i in split(line," ")]
        lo, hi = -4BIG, 4BIG
        if occursin("if", line)
            if sec[6] == "<"
                hi = sec[7] - 1
            else
                lo = sec[7] + 1
            end
        end
        runs = Tuple{Int,Int,Int}[]
        stays = Tuple{Int,Int,Int}[]
        for (a, b, n) in ranges
            if max(a, lo) <= min(b, hi)
                push!(runs, (max(a, lo), min(b, hi), n))
            end
            if a < lo
                push!(stays, (a, min(b, lo-1), n))
            end
            if b > hi
                push!(stays, (max(a, hi+1), b, n))
            end
        end
        if sec[1] == "acc"
            runs = [(a + sec[3], b + sec[3], n) for (a, b, n) in runs]
        else
            runs = [(sec[1] - b, sec[1] - a, n) for (a, b, n) in runs]
        end
        ranges = combine(vcat(runs, stays))
    end

    ans2 = sum(n for (a, b, n) in ranges if a <= 2026 <= b)
    println("Part 2 answer: $ans2")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day11.txt") : ARGS[1])