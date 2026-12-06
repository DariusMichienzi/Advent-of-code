data = split.(readlines("/Users/er19801/Advent-of-code/2026/DataFiles/Day06.txt"), "-")

cons = Dict()
for i in data
    append!(get!(cons, parse(Int, i[1]), Int[]), parse.(Int, split(i[2], ",")))
end

for i in collect(keys(cons))
    for j in cons[i]
        if !(j in keys(cons))
            cons[j] = [i]
        else
            unique!(push!(cons[j], i))
        end
    end
end

square_side = isqrt(length(keys(cons)))
mat = zeros(Int64, square_side, square_side)

corners = filter(((k, v),) -> length(v) == 2, cons)
on_border(x) = length(cons[x]) < 4

mat[1, 1] = first(keys(corners))
mat[1, 2] = cons[mat[1, 1]][1]
for c in 3:square_side
    prev, cur = mat[1, c-2], mat[1, c-1]
    mat[1, c] = only(filter(x -> length(cons[x]) < 4 && x != prev, cons[cur]))
end

placed = Set(mat[1, :])
for r in 2:square_side, c in 1:square_side
    mat[r, c] = only(setdiff(cons[mat[r-1, c]], placed))
    push!(placed, mat[r, c])
end

mid = (square_side + 1) ÷ 2
ans1 = mat[mid, mid]
println("Part 1 answer: $ans1")

#part 2 

function Orientations(C)
    r = C[1]
    c = C[2]
    return CartesianIndex.([(r,c),(r,-c),(-r,c),(-r,-c),(c,r),(c,-r),(-c,r),(-c,-r)])
end

p1 = findfirst(x->x==1,mat)
p2 = findfirst(x->x==2,mat) 
p3 = findfirst(x->x==3,mat)

shift = CartesianIndex(47,30) .- Orientations(p1)

k = 0
for i in 1:8
    if Orientations(p2)[i] + shift[i] == CartesianIndex(29, 59) && Orientations(p3)[i] + shift[i] == CartesianIndex(56, 35)
        global k = i 
        break
    end
end

p2026 = findfirst(x->x==2026, mat)
ans2 = Tuple(Orientations(p2026)[k] + shift[k])
println("Part 2 answer: $ans2")