import sys, glob
try:
    from lupa import lua51 as lupa
except ImportError:
    import lupa
lua = lupa.LuaRuntime()
check = lua.eval("function(src, name) local f, err = loadstring and loadstring(src, name) or load(src, name); return err end")
bad = 0
for p in sorted(glob.glob(sys.argv[1] + "/**/*.lua", recursive=True)):
    err = check(open(p, encoding="utf-8").read(), "@" + p)
    if err:
        bad += 1; print("ERREUR", err)
print(lua.eval("_VERSION"), "fichiers OK" if not bad else "%d erreurs" % bad)
