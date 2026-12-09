data = permutedims(stack(readlines("/Users/er19801/Advent-of-code/2026/DataFiles/Day09_test.txt")))

mat = copy(data)
boarders = [CartesianIndex(-1,0),CartesianIndex(0,1),CartesianIndex(1,0),CartesianIndex(0,-1)] #top,right,bottom,left

top = Dict{Char,Vector{Char}}('#'=>['|','J','L'],'.'=>[],'|'=>['-','F','7'],'-'=>['|','J','L'],'F'=>['-','F','7'],'7'=>['-','F','7'],'L'=>['|','J','L'],'J'=>['|','J','L']) 
right = Dict{Char,Vector{Char}}('#'=>['-','F','L'],'.'=>[],'|'=>['-','F','L'],'-'=>['|','J','7'],'F'=>['-','F','L',],'7'=>['|','J','7'],'L'=>['-','F','L'],'J'=>['|','J','7']) 
bottom = Dict{Char,Vector{Char}}('#'=>['|','F','7'],'.'=>[],'|'=>['-','L','J'],'-'=>['|','F','7'],'F'=>['|','F','7'],'7'=>['|','F','7'],'L'=>['-','L','J'],'J'=>['-','L','J'])
left   = Dict{Char,Vector{Char}}('#'=>['-','7','J'],'.'=>[],'|'=>['-','7','J'],'-'=>['|','F','L'],'F'=>['|','F','L'],'7'=>['-','7','J'],'L'=>['|','F','L'],'J'=>['-','7','J']) 

times = Dict('.'=>0,'#'=>0,'|'=>2,'-'=>3,'F'=>5,'7'=>7,'L'=>11,'J'=>13)

P = [top,right,bottom,left]
changed = true
while changed
    global changed = false                                
    for i in CartesianIndices(mat)
        mat[i] == '.' || continue                          
        possible = ['.','|','-','F','J','L','7']           
        for k in eachindex(boarders)
            filter!(x -> !(x in P[k][get(mat,i+boarders[k],'#')]), possible)   # ← mat, not data
        end
        if length(possible) == 2
            mat[i] = possible[2]
            global changed = true                          
        end
    end
end

ans1 = sum((1 + (i[1]-1) + (i[2]-1)*1000) * times[mat[i]] for i in CartesianIndices(mat))
println("Part 1 answer: $ans1")
