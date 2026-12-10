use mlua::{Lua, Result};
use std::fs;

// Pequeño arnés: ejecuta un test en Luau y le da una función `loadmod(ruta)`
// que compila un archivo .luau como función (como haría Roblox con un ModuleScript).
fn main() -> Result<()> {
    let args: Vec<String> = std::env::args().collect();
    let src_dir = args[1].clone();
    let test_file = args[2].clone();

    let lua = Lua::new();
    lua.globals().set("SRC", src_dir.clone())?;

    let loadmod = lua.create_function(move |lua, rel: String| {
        let path = format!("{}/{}", src_dir, rel);
        let code = fs::read_to_string(&path)
            .map_err(|e| mlua::Error::runtime(format!("no se pudo leer {}: {}", path, e)))?;
        lua.load(&code).set_name(rel).into_function()
    })?;
    lua.globals().set("loadmod", loadmod)?;

    let test_code = fs::read_to_string(&test_file)
        .map_err(|e| mlua::Error::runtime(format!("no se pudo leer {}: {}", test_file, e)))?;
    lua.load(&test_code).set_name("test").exec()
}
