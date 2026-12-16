using Base: UUID, PkgId

function run_notebook(notebook_path, plants)
    pluto = Base.root_module(PkgId(UUID("c3e4b0f8-55cb-11ea-2926-15256bba5781"), "Pluto"))
    dingetjes = Base.root_module(PkgId(UUID("6e696c72-6542-2067-7265-42206c756150"), "AbstractPlutoDingetjes"))
    runner = pluto.PlutoRunner
    notebook_id = UUID("b6371901-e990-4429-a3b6-f3dce7bde000")
    workspace = Module(Symbol("workspace#bake"))
    Core.eval(workspace, :(const PlutoRunner = $runner))
    Core.eval(workspace, :(using .PlutoRunner: @bind))
    Core.eval(workspace, :(using Markdown, InteractiveUtils))
    Core.eval(workspace, :(const $(runner.PLUTO_INNER_MODULE_NAME) = $workspace))

    loaded = pluto.load_notebook_nobackup(notebook_path; skip_nbpkg=true)
    loaded.topology = pluto.static_resolve_topology(pluto.updated_topology(loaded.topology, loaded, loaded.cells))
    pluto.update_disabled_cells_dependency!(loaded)
    pluto.update_skipped_cells_dependency!(loaded)
    pluto.update_dependency_cache!(loaded)
    @assert isempty(pluto.topological_order(loaded).errable)
    println("notebook analysis ", basename(notebook_path), " cells=", length(loaded.cells))

    notebook = read(notebook_path, String)
    header = r"(?m)^# ╔═╡ "
    cells = split(notebook, header)[2:end-1]
    ids = UUID[first(split(cell, '\n'; limit=2)) |> UUID for cell in cells]
    formatted = Dict{UUID,Any}()
    old_notebook = runner.notebook_id[]
    old_cell = runner.currently_running_cell_id[]
    old_bonds = copy(runner.registered_bond_elements)
    loaded_ref = dingetjes._loaded_ref
    was_loaded = loaded_ref[]
    logs = Channel{Any}(Inf)
    runner.setup_plutologger(notebook_id, logs)
    runner.notebook_id[] = notebook_id
    clock() = ccall(:jl_clock_now, Float64, ())
    function run_cell(id, expression; user_requested_run=true)
        t = clock()
        runner.run_expression(workspace, expression, notebook_id, id;
            capture_stdout=false, user_requested_run)
        r = Base.invokelatest(runner.formatted_result_of,
            notebook_id, id, false, String[], nothing, workspace; capture_stdout=false)
        body, mime = r.output_formatted
        if r.errored || mime == MIME"application/vnd.pluto.stacktrace+object"()
            message = body isa AbstractDict ? get(body, :msg, body) : body
            error("notebook cell $id: $message")
        end
        println("notebook workload ", id, " mime=", mime, " wall=", clock() - t, " runtime_ns=", r.runtime)
        formatted[id] = (body, mime)
    end
    expressions = [Meta.parseall(last(split(cell, '\n'; limit=2)); filename=basename(notebook_path)) for cell in cells]
    try
        was_loaded || dingetjes.__init__()
        for (i, (id, expression)) in enumerate(zip(ids, expressions))
            run_cell(id, expression)
            if !plants && i == 8
                Core.eval(workspace, :(n = 10))
            end
            if i == 1
                Base.invokelatest(runner.load_integrations_if_needed)
            end
        end
        plants || return nothing
        any(x -> occursin("pluto.table", string(last(x))), values(formatted)) ||
            error("Pluto never formatted a table")
        Core.eval(workspace, :(last_day = 6))
        for i in 6:10
            run_cell(ids[i], expressions[i]; user_requested_run=false)
        end
        @assert Core.eval(workspace, :(size(filtered, 1))) == 12
        body, mime = formatted[ids[10]]
        @assert mime == MIME"text/html"() && occursin("<script", body)
        println("notebook workload ok, slider 4 → 6, 12 rows, plot markup ", sizeof(body), " bytes")
    finally
        close(logs)
        delete!(runner.pluto_log_channels, notebook_id)
        for id in ids
            for state in (runner.cell_results, runner.cell_runtimes, runner.cell_published_objects,
                    runner.cell_registered_bond_names, runner.cell_expanded_exprs,
                    runner.tree_display_extra_items, runner.pluto_cell_loggers, runner.computers,
                    runner.UseEffectCleanups.cell_cleanup_functions)
                delete!(state, id)
            end
            runner.unregister_js_link(id)
        end
        merge!(empty!(runner.registered_bond_elements), old_bonds)
        loaded_ref[] = was_loaded
        runner.notebook_id[] = old_notebook
        runner.currently_running_cell_id[] = old_cell
    end
    return nothing
end
