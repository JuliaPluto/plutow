
let workload = Module()
    Base.include(workload, joinpath(@__DIR__, "registry.jl"))
    Base.include(workload, joinpath(@__DIR__, "starter.jl"))
    for (name, plants) in (("Welcome.jl", false), ("Plant growth.jl", true))
        Base.invokelatest(() -> workload.run_notebook(joinpath(@__DIR__, name), plants))
    end
end
