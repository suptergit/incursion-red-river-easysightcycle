-- EasySightCycle 0.1.6 | suptergit | Implementation by Codex
local c=dofile(arg[1].."/cycle.lua")
local function check(sights,expected,point)
    local list=assert(c.build(sights,point))
    assert(#list==#expected)
    for n,v in ipairs(list) do
        assert(v[1]..v[2]==expected[n])
        for _,d in ipairs({1,-1}) do
            local dest,why=c.step(list,v[1],v[2],d,true,false)
            assert(dest==list[n+d])
            assert(dest==c.step(list,v[1],v[2],-d,true,true))
            if dest then
                assert(c.step(list,dest[1],dest[2],-d,true,false)==v)
            else assert(why=="endpoint") end
        end
        assert(not c.step(list,v[1],v[2],1,false,false))
    end
    assert(not c.step(list,99,1,1,true,false))
end
check({{1,4,8},{1,4},{1}},{"13","12","11","22","21","31","00"},true)
check({{1},{1}},{"11","21"},false)
check({{1}},{"11"},false)
check({{1}},{"11","00"},true)
assert(not c.build({},true))
assert(not c.build({{4,1}},true))
assert(not c.build({{}},true))
print("Cycle tests passed")
