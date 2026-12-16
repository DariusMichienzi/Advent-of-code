function main(file)
    data = parse.(Int,readlines(file))  #read in the data and parse as a vector of Int

    num = Dict{Int,Int}(i => count(==(i), data) for i in unique(data))  #define a dictionary where each unique value in data is assigned its count in the data

    counts  = sort!(collect(values(num)); rev = true)
    top3    = counts[1:3]
    bottom3 = counts[end-2:end]

    ans1 = prod(k for (k, v) in num if v in top3) 

    println("Part 1 answer: $ans1") 

    #part 2

    ans2 = prod(k for (k, v) in num if v in bottom3)

    println("Part 2 answer: $ans2")  #print to line the answer

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day01.txt") : ARGS[1])