function BuildUnit(chars, len)
    unit = Char[]
    for col in 1:len
        column  = @view chars[col:len:end]
        letters = unique(filter(c -> c != '?', column))
        if length(letters) > 1
            return nothing
        end
        push!(unit, isempty(letters) ? '?' : letters[1])
    end
    return String(unit)
end

function ShortestUnit(text)
    chars = collect(text)
    for len in 1:length(chars)
        unit = BuildUnit(chars, len)
        if unit !== nothing
            return unit
        end
    end
end

function main(file)

    data = readlines(file)

    ans1 = sum(length.(ShortestUnit.(data)))

    println("Part 1 answer: $ans1")

    #part 2

    ans2 = length(ShortestUnit(prod(data)))

    println("Part 2 answer: $ans2")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day04.txt") : ARGS[1])