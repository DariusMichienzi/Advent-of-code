function append(T::Integer,A::String)
    candidate = 10*T + parse(Int,A)
    if ndigits(candidate) >= 5
        return T
    else
        return candidate
    end
end

function multiply(T::Integer,A::String)
    candidate = T*parse(Int,replace(A,"*"=>""))
    if ndigits(candidate) >= 5
        return T
    else
        return candidate
    end
end

function divide(T::Integer,A::String)
    return T ÷ parse(Int,replace(A,"/"=>""))
end

function substitute(T::Integer,A::String)
    N = split(A,"->")
    return parse(Int,replace(string(T),"$(N[1])"=>"$(N[2])"))
end

function oct(T::Integer,A::String)
    candidate = parse(Int, string(T, base=8))
    if ndigits(candidate) >= 5
        return T
    else
        return candidate
    end
end

function bksp(T::Integer,A::String)
    return T ÷ 10
end

function main(file)
    data = replace.(String.(split(readline(file)," ")),"["=>"","]"=>"")

    buttons = Dict{String,Function}()

    for button in data
        if 'o'in button
            buttons[button] = oct
        elseif 'b' in button
            buttons[button] = bksp
        elseif '>' in button
            buttons[button] = substitute
        elseif '*' in button
            buttons[button] = multiply
        elseif '/' in button
            buttons[button] = divide
        else
            buttons[button] = append
        end
    end

    singles = [[x] for x in data]
    pairs   = [[x, y]    for x in data for y in data]
    triples = [[x, y, z]  for x in data for y in data for z in data]


    reached = Set(0)
    for press in [singles; pairs; triples]
        T = 0
            for i in press
                T = buttons[i](T,i)::Int
            end
        push!(reached,T)
    end
    ans1 = sum(reached)
    println("Part 1 answer: $ans1")

    #part 2

    reached = Set(0)
    tested = Dict{Tuple{String,Int},Int}()

    changed = true
    while changed
        changed = false
        for i in reached
            for button in data
                if !((button,i) in keys(tested))
                    res = buttons[button](i,button)::Int
                    push!(reached,res)
                    tested[(button,i)] = res
                    changed = true
                end
            end
        end
    end

    ans2= sum(reached)
    println("Part 2 answer: $ans2")

end

main(isempty(ARGS) ? joinpath(@__DIR__, "DataFiles", "Day05.txt") : ARGS[1])