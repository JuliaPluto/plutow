### A Pluto.jl notebook ###
# v1.1.0

using Markdown
using InteractiveUtils

# This Pluto notebook uses @bind for interactivity. When running this notebook outside of Pluto, the following 'mock version' of @bind gives bound variables a default value (instead of an error).
macro bind(def, element)
    #! format: off
    quote
        local iv = try Base.loaded_modules[Base.PkgId(Base.UUID("6e696c72-6542-2067-7265-42206c756150"), "AbstractPlutoDingetjes")].Bonds.initial_value catch; b -> missing; end
        local el = $(esc(element))
        global $(esc(def)) = Core.applicable(Base.get, el) ? Base.get(el) : iv(el)
        el
    end
    #! format: on
end

# ╔═╡ 897f8f0b-388a-5fb8-a118-fa2c4627590d
md"""
# Julia, running in this page

Everything here runs **inside your browser tab**: Julia compiled to WebAssembly, running Pluto's own server in a background worker. Nothing is sent to a server: the editor talks to Julia over a connection that never leaves the page.

Edit any cell and press **Shift+Enter** to run it, or add a cell with the **+** button between cells. Cells that depend on each other re-run automatically.
"""

# ╔═╡ b4972533-e9d0-5c23-ba9c-ce7d698d5d35
(VERSION, Sys.ARCH, Sys.KERNEL)

# ╔═╡ 58596238-42d5-5334-ad4d-e6b483e72941
1 + 1

# ╔═╡ c308de22-616f-5004-875e-117f7e526b4d
big(2)^100

# ╔═╡ 4e5ba58f-0672-521b-b0b8-2f8408bb6c33
r = 0.5:0.5:3

# ╔═╡ 3daa5209-1181-5b9c-9032-da464a580b2c
sum(x^2 for x in r)

# ╔═╡ d94d188f-592d-597e-88c4-1d53b782a946
md"""
## A slider

`@bind` connects an HTML input to a Julia variable: drag the slider and the cells that use `n` run again.
"""

# ╔═╡ 77b397ca-3d11-56bd-9f57-e8a1335e9ff2
@bind n html"<input type=range min=1 max=30 value=10>"

# ╔═╡ 8175fa8b-7e0d-55c7-97eb-0a3faafa3a70
row = [binomial(n, k) for k in 0:n]

# ╔═╡ 3d08c0b5-d7ab-586c-96f7-474eab6a21d4
let
    top = maximum(row)
    bars = map(enumerate(row)) do (i, v)
        h = round(Int, 120 * v / top)
        """<div title="$(i - 1): $v" style="width:$(max(2, 300 ÷ length(row)))px;height:$(h)px;background:hsl($(200 + 4i),60%,55%);border-radius:2px 2px 0 0"></div>"""
    end
    HTML("""<div style="display:flex;align-items:flex-end;gap:2px;height:125px">$(join(bars))</div>
    <p style="font-size:0.9em;opacity:0.7">Row $n of Pascal's triangle: $(length(row)) numbers adding up to 2^$n = $(sum(row)).</p>""")
end

# ╔═╡ 9ba9007d-7971-587f-90d6-719c1dffb42d
md"""
## Linear algebra
"""

# ╔═╡ 663f100c-b166-5986-822e-9e3dedb255c1
using LinearAlgebra

# ╔═╡ d56c4d69-e054-55bd-b2b6-8dd287d7d52e
A = [4.0 1 0; 1 3 1; 0 1 2]

# ╔═╡ d145f574-3d7d-57eb-8da4-87b666b89d3b
eigvals(A)

# ╔═╡ 77396dcf-0b90-5bad-83f8-f4779c9fad60
x = A \ [1.0, 2, 3]

# ╔═╡ 24f39fa5-a49b-53ea-acf4-9ddada5eb3c0
A * x ≈ [1, 2, 3], det(A), norm(A)

# ╔═╡ b2a61d4c-d845-5b5a-bede-82b0853a97c2
md"""
## Files and packages

Pluto saves the cells you run in this browser. You can also read and write files in `/home/web`. Use **Notebooks** to switch examples or download a copy of your files before clearing browser storage.

Open **Plant growth** from that menu to try `DataFrames`, `PlutoUI` and `PlutoPlotly`. To install a package, add a cell with `using JSON3`. The first install downloads the General registry. You can also manage packages manually with `Pkg.add`.

Errors in your own code show up as Pluto normally shows them, under the cell.
"""

# ╔═╡ Cell order:
# ╟─897f8f0b-388a-5fb8-a118-fa2c4627590d
# ╠═b4972533-e9d0-5c23-ba9c-ce7d698d5d35
# ╠═58596238-42d5-5334-ad4d-e6b483e72941
# ╠═c308de22-616f-5004-875e-117f7e526b4d
# ╠═4e5ba58f-0672-521b-b0b8-2f8408bb6c33
# ╠═3daa5209-1181-5b9c-9032-da464a580b2c
# ╟─d94d188f-592d-597e-88c4-1d53b782a946
# ╠═77b397ca-3d11-56bd-9f57-e8a1335e9ff2
# ╠═8175fa8b-7e0d-55c7-97eb-0a3faafa3a70
# ╠═3d08c0b5-d7ab-586c-96f7-474eab6a21d4
# ╟─9ba9007d-7971-587f-90d6-719c1dffb42d
# ╠═663f100c-b166-5986-822e-9e3dedb255c1
# ╠═d56c4d69-e054-55bd-b2b6-8dd287d7d52e
# ╠═d145f574-3d7d-57eb-8da4-87b666b89d3b
# ╠═77396dcf-0b90-5bad-83f8-f4779c9fad60
# ╠═24f39fa5-a49b-53ea-acf4-9ddada5eb3c0
# ╟─b2a61d4c-d845-5b5a-bede-82b0853a97c2
