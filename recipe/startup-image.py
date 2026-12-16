"""Stage the trusted starter workload in a private application prefix."""
from pathlib import Path
import gzip
import io
import shutil
import sys
import tarfile

prefix, source, inputs, revise = map(Path, sys.argv[1:])
tools = prefix / 'share/julia/wasi/wasm-image'
for name in ['held.jl', 'pkg-workload.jl', 'repl-workload.jl']:
    shutil.copyfile(source / 'contrib/wasm-image' / name, tools / name)
registry = b'''name = "Local"
uuid = "7af484af-8188-4238-9515-48aba59885a5"
[packages]
"31ccbd04-e275-4708-aa49-a2502e239919" = { name = "ImageWorkload", path = "I/ImageWorkload" }
'''
with gzip.GzipFile(tools / 'registry.tar.gz', 'wb', mtime=0) as compressed:
    with tarfile.open(fileobj=compressed, mode='w') as archive:
        header = tarfile.TarInfo('Registry.toml')
        header.size = len(registry)
        archive.addfile(header, io.BytesIO(registry))
for path in [inputs / 'fixtures/starter.jl', inputs / 'fixtures/registry.jl',
             inputs / 'inputs/Welcome.jl', inputs / 'inputs/Plant growth.jl']:
    shutil.copyfile(path, tools / path.name)
shutil.copyfile(revise / 'workload.jl', tools / 'revise-workload.jl')
project = tools / 'pluto-project.jl'
project.write_text((source / 'contrib/wasm-image/project.jl').read_text() +
                   '\nBase.include(Main, joinpath(@__DIR__, "revise-workload.jl"))\n' +
                   (inputs / 'fixtures/workload.jl').read_text())
launcher = prefix / 'bin/julia-wasm-image'
text = launcher.read_text()
for old, new in [
    ('"$program/project.jl"', '"$program/pluto-project.jl"'),
    ('--env=JULIA_NUM_THREADS=1', '--env=WASI_IMAGE_HELD=1 --env=JULIA_NUM_THREADS=1'),
    ('--compress-sysimage=no', '--heap-size-hint=9G --compress-sysimage=no'),
    ('run_stage emit "$wasi_emitter"', 'cp "$stage/guest.log" "$out.guest.log"\nrun_stage emit "$wasi_emitter"'),
    ('    echo "Linking $dest"', '''    if [[ -n ${RETAIN_STARTUP:-} ]]; then
        mkdir "$RETAIN_STARTUP"
        cp -rL "$stage/emitted" "$RETAIN_STARTUP/"
        cp "$stage/guest.log" "$RETAIN_STARTUP/"
        cp -R "$depot" "$RETAIN_STARTUP/"
    fi
    echo "Linking $dest"'''),
    ('    mkdir -p "$dest/bin"', '''    if [[ -n ${CONTROL_LINK:-} ]]; then
        run "$CONTROL_LINK" --no-entry -o "$work/control.wasm" "$stage/emitted/manifest.json" "$entry/loader_exe.o"
        mkdir "$out.control"
        run "$wasi_python" "$wasi_share/wasm-split-data.py" --chunk-size single "$work/control.wasm" "$out.control/julia.wasm"
    fi
    mkdir -p "$dest/bin"'''),
]:
    if text.count(old) != 1:
        raise ValueError(f'Unexpected application launcher at {old}')
    text = text.replace(old, new)
pluto_launcher = launcher.with_name('julia-wasm-pluto-image')
pluto_launcher.write_text(text)
shutil.copymode(launcher, pluto_launcher)
