function main(file)

    data = stack(readlines(file))
    trees = Tuple.(findall(x->x=='#',data[1:end,1:end]))

    treeset = Set(trees)

    pairs = ((trees[i], trees[j]) for i in 1:length(trees)-1 for j in i+1:length(trees))

    ans1 = Set{Set{Tuple{Int,Int}}}()
    ans2 = Set{Set{Tuple{Int,Int}}}()

    for p in pairs
        (a,b) = p
        dx, dy = b .- a
        c = b .+ (dy, -dx)
        d = a .+ (dy, -dx)
        if c in treeset && d in treeset
            push!(ans2, Set((a,b,c,d)))
            if dx == 0 || dy == 0
                push!(ans1, Set((a,b,c,d)))
            end
        end
    end

    println("Part 1 answer: $(length(ans1))")
    println("Part 2 answer: $(length(ans2))")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day03.txt") : ARGS[1])