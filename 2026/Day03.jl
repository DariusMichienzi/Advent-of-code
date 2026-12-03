data = stack(readlines("/Users/er19801/Advent-of-code/2026/DataFiles/Day03.txt"))
trees = Tuple.(findall(x->x=='#',data[1:end,1:end]))
pairs = [(trees[i], trees[j]) for i in 1:length(trees)-1 for j in i+1:length(trees)]

ans1 = Set()
ans2 = Set()

for p in pairs
    (a,b) = p
    dx, dy = b .- a
    c = b .+ (dy, -dx)
    d = a .+ (dy, -dx)
    if c in trees && d in trees
        push!(ans2, Set([a,b,c,d]))
        if dx == 0 || dy == 0
            push!(ans1, Set([a,b,c,d]))
        end 
    end
end

println("Part 1 answer: $(length(ans1))")
println("Part 2 answer: $(length(ans2))")