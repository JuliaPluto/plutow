### A Pluto.jl notebook ###
# v1.1.0

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde001
begin
    using DataFrames
    using PlutoUI
    using PlutoPlotly
    using Markdown
end

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde002
md"""
# Plant growth

Change the day range or treatment to update the table and plot.
"""

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde003
measurements = DataFrame(
    day = [1, 2, 3, 4, 5, 6, 1, 2, 3, 4, 5, 6],
    treatment = repeat(["Control", "Fertilized"]; inner=6),
    height_cm = [10.0, 10.5, 11.2, 11.7, 12.1, 12.9, 10.0, 11.1, 12.7, 14.2, 15.8, 17.4],
)

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde004
md"""
## Filter the measurements

Last day $(@bind last_day Slider(1:6; default=4, show_value=true))

Treatment $(@bind treatment Select(["Both", "Control", "Fertilized"]))

Plot title $(@bind plot_title TextField(; default="Plant height"))

Group by treatment $(@bind show_groups CheckBox(; default=true))
"""

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde005
TableOfContents()

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde006
filtered = filter(row -> row.day <= last_day &&
    (treatment == "Both" || row.treatment == treatment), measurements)

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde007
summary_table = let
    labels = DataFrame(treatment=["Control", "Fertilized"], color=["#53678a", "#238064"])
    means = combine(groupby(filtered, :treatment), :height_cm => (v -> sum(v) / length(v)) => :mean_height_cm)
    leftjoin(means, labels; on=:treatment)
end

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde008
describe(filtered)

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde009
md"""
## Height by day

The filter currently includes **$(nrow(filtered))** measurements through day **$(last_day)**.
"""

# ╔═╡ b6371901-e990-4429-a3b6-f3dce7bde00a
let
    traces = if show_groups
        [scatter(; x=rows.day, y=rows.height_cm, mode="lines+markers", name=first(rows.treatment))
            for rows in groupby(filtered, :treatment)]
    else
        [scatter(; x=filtered.day, y=filtered.height_cm, mode="markers", name="All measurements")]
    end
    PlutoPlotly.plot(traces, Layout(; title=plot_title, xaxis_title="Day", yaxis_title="Plant height (cm)"))
end

# ╔═╡ Cell order:
# ╠═b6371901-e990-4429-a3b6-f3dce7bde001
# ╟─b6371901-e990-4429-a3b6-f3dce7bde002
# ╠═b6371901-e990-4429-a3b6-f3dce7bde003
# ╟─b6371901-e990-4429-a3b6-f3dce7bde004
# ╠═b6371901-e990-4429-a3b6-f3dce7bde005
# ╠═b6371901-e990-4429-a3b6-f3dce7bde006
# ╠═b6371901-e990-4429-a3b6-f3dce7bde007
# ╠═b6371901-e990-4429-a3b6-f3dce7bde008
# ╟─b6371901-e990-4429-a3b6-f3dce7bde009
# ╠═b6371901-e990-4429-a3b6-f3dce7bde00a
