package llua;

/** Browser version of linc_luajit's LuaL (see Lua.hx). */
class LuaL
{
	/**
	 * Psych scripts are written for LuaJIT (Lua 5.1); Fengari is Lua 5.3.
	 * These give back the 5.1 names the scripts may use.
	 */
	static final COMPAT:String = "
unpack = unpack or table.unpack
loadstring = loadstring or load
table.getn = table.getn or function(t) return #t end
math.pow = math.pow or function(a, b) return a ^ b end
math.mod = math.mod or math.fmod
math.ldexp = math.ldexp or function(m, e) return m * 2.0 ^ e end
string.gfind = string.gfind or string.gmatch
bit = bit or {
	band = function(a, b) return math.tointeger(a) & math.tointeger(b) end,
	bor = function(a, b) return math.tointeger(a) | math.tointeger(b) end,
	bxor = function(a, b) return math.tointeger(a) ~ math.tointeger(b) end,
	bnot = function(a) return ~math.tointeger(a) end,
	lshift = function(a, n) return math.tointeger(a) << n end,
	rshift = function(a, n) return math.tointeger(a) >> n end,
	tobit = function(a) return math.tointeger(a) end
}
";

	public static function newstate():State
		return Lua.F.lauxlib.luaL_newstate();

	public static function openlibs(L:State):Void
	{
		Lua.F.lualib.luaL_openlibs(L);
		run(L, COMPAT, 'compat');
	}

	public static function dostring(L:State, code:String):Int
		return run(L, code, 'string');

	public static function dofile(L:State, path:String):Int
	{
		var code = WebFS.File.getContent(path);
		if (code == null)
		{
			Lua.lastError = 'cannot open ' + path;
			return 1;
		}
		return run(L, code, path);
	}

	static function run(L:State, code:String, name:String):Int
	{
		var api:Dynamic = Lua.api;
		var status:Int = Lua.F.lauxlib.luaL_loadbuffer(L, Lua.str(code), null, Lua.str('@' + name));
		if (status == 0)
		{
			try
			{
				status = api.lua_pcall(L, 0, -1, 0); // LUA_MULTRET
			}
			catch (e:Dynamic)
			{
				Lua.lastError = Std.string(e);
				return 2;
			}
		}
		if (status != 0)
		{
			Lua.lastError = api.lua_gettop(L) > 0 && api.lua_type(L, -1) == Lua.LUA_TSTRING ? api.lua_tojsstring(L, -1) : 'error ' + status;
			api.lua_settop(L, 0);
			trace('Lua error in $name: ${Lua.lastError}');
		}
		else
			api.lua_settop(L, 0);
		return status;
	}
}
