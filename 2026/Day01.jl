data = parse.(Int,readlines("/Users/er19801/Advent-of-code/2026/DataFiles/Day01.txt"))  #read in the data and parse as a vector of Int

num = Dict([i=>count(x->x==i,data) for i in unique(data)])                              #define a dictionary where each unique value in data is assigned its count in the data

ans1 = prod([k for (k, v) in num if v in sort(values(num), rev=true)[1:3]])             #answer 1 is the product of the keys of this Dict where the value is in the top 3 most common values

println("Part 1 answer: $ans1")                                                         #print to line the answer 

#part 2 

ans2 = prod([k for (k, v) in num if v in sort(values(num))[1:3]])                       #answer 2 is the same as for one but without the need to reverse sort as to get least common values

println("Part 2 answer: $ans2")                                                         #print to line the answer 