function locate(p, seed, mem = Dict{Int,Char}())

    if p in keys(mem)
        return mem[p]
    end

    s = length(seed)
    L(n) = s + ((n*(n+1))÷2)

    if p <= s
        letter = seed[p]
    else
        N = cld(isqrt(8 * (p - s)), 2)
        k = p - L(N-1)
        letter = locate(2N-k, seed, mem)
    end
    mem[p] = letter
    return letter
end

function main(file)
    data = readlines(file)

    seed = String(split(data[1]," ")[2])
    start = parse(Int,split(data[2]," ")[3])
    len = parse(Int,split(data[3]," ")[3])

    ans1 = prod(locate.(start:start+len-1,seed))
    println("Part 1 answer: $ans1")

    #part 2

    ans2 = prod(locate.(start+10^14:start+10^14+len-1,seed))
    println("Part 2 answer: $ans2")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day08.txt") : ARGS[1])