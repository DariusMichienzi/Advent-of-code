data = split(readline("DataFiles/Day02.txt"),"")

function RoboDistance(data)
    trans = Dict("r"=>0,"o"=>1,"y"=>2,"g"=>3,"b"=>4,"v"=>5)
    p = 0
    ans1 = 0
    for i in data
        if (trans[i] - p) == 0
            ans1 += 6
        else
            ans1 += mod((trans[i] - p),6)
        end
        p = trans[i]
    end
    return ans1
end
    
println("Part 1 answer: $(RoboDistance(data))")

#part 2 

function Alph(S)
    trans = Dict("r"=>0,"o"=>5,"y"=>4,"g"=>3,"b"=>2,"v"=>1)
    return trans[S]
end

println("Part 2 answer: $(RoboDistance(sort(data,by=Alph)))")
