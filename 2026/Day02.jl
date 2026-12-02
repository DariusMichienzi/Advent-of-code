data = split(readline("/Users/er19801/Advent-of-code/2026/DataFiles/Day02.txt"),"") #read in the data and split into a vector

ans1 = sum(replace(mod.(diff(pushfirst!(parse.(Int,replace.(data,"r"=>0,"o"=>1,"y"=>2,"g"=>3,"b"=>4,"v"=>5)),0)),6),0=>6))  #replaces colours with position mod 6. The difference between each found mod 6 with zeros replaced with 6 then sum off all distances 
println("Part 1 answer: $ans1")

#part 2 

ans2 = sum(replace(mod.(diff(pushfirst!(parse.(Int,replace.(sort(data,by=x-> Dict("r"=>0,"o"=>5,"y"=>4,"g"=>3,"b"=>2,"v"=>1)[x]),"r"=>0,"o"=>1,"y"=>2,"g"=>3,"b"=>4,"v"=>5)),0)),6),0=>6))  #same as part one but sorted by a different dict before performing 
println("Part 2 answer: $ans2")

