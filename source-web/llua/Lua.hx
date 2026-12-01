package llua;

/**
 * Browser version of linc_luajit's llua API, running on Fengari (Lua 5.3 written in JavaScript,
 * loaded by index.html as the global "fengari"). Only what Psych's FunkinLua uses is here.
 */
class Lua
{
	public static inline var LUA_TNIL:Int = 0;
	public static inline var LUA_TBOOLEAN:Int = 1;
	public static inline var LUA_TLIGHTUSERDATA:Int = 2;
	public static inline var LUA_TNUMBER:Int = 3;
	public static inline var LUA_TSTRING:Int = 4;
	public static inline var LUA_TTABLE:Int = 5;
	public static inline var LUA_TFUNCTION:Int = 6;

	public static var F(get, never):Dynamic;
	static inline function get_F():Dynamic
		return js.Syntax.code('window.fengari');

	public static var api(get, never):Dynamic;
	static inline function get_api():Dynamic
		return js.Syntax.code('window.fengari.lua');

	public static inline function str(s:String):Dynamic
		return F.to_luastring(s == null ? '' : s);

	/** Error text from the last failed LuaL.dofile / dostring (Lua.tostring(L, errorCode) returns it). */
	public static var lastError:String = null;

	public static function version():String
		return 'Lua 5.3 (Fengari)';

	public static function versionJIT():String
		return 'none (browser)';

	public static function init_callbacks(L:State):Void {}

	public static function getglobal(L:State, name:String):Int
		return api.lua_getglobal(L, str(name));

	public static function setglobal(L:State, name:String):Void
		api.lua_setglobal(L, str(name));

	public static function pcall(L:State, nargs:Int, nresults:Int, errfunc:Int):Int
	{
		try
		{
			return api.lua_pcall(L, nargs, nresults, errfunc);
		}
		catch (e:Dynamic)
		{
			trace('Lua pcall error: ' + e);
			return 2;
		}
	}

	public static function type(L:State, idx:Int):Int
	{
		// Psych only asks type() about pcall's result: it passes the status (0, or an error code like 2),
		// which means "the value on top" (the return value or the error message). Reading the top
		// lets Psych pop the error message; otherwise one message per missing callback piled up
		// every frame until Fengari's stack overflowed (LuaJIT grows its stack silently).
		if (idx >= 0)
			idx = -1;
		if (!valid(L, idx))
			return LUA_TNIL;
		return api.lua_type(L, idx);
	}

	public static function tostring(L:State, idx:Int):String
	{
		if (!valid(L, idx))
			return idx > 0 ? lastError : null;
		var t:Int = api.lua_type(L, idx);
		if (t != LUA_TSTRING && t != LUA_TNUMBER)
			return idx > 0 ? lastError : null;
		return api.lua_tojsstring(L, idx);
	}

	public static function pop(L:State, n:Int):Void
	{
		var top:Int = api.lua_gettop(L);
		if (n > top)
			n = top;
		if (n > 0)
			api.lua_pop(L, n);
	}

	public static function gettop(L:State):Int
		return api.lua_gettop(L);

	public static function close(L:State):Void
		api.lua_close(L);

	static function valid(L:State, idx:Int):Bool
	{
		if (L == null || idx == 0)
			return false;
		var top:Int = api.lua_gettop(L);
		return idx > 0 ? idx <= top : -idx <= top;
	}
}

class Lua_helper
{
	/** Makes a Haxe function callable from Lua as a global. */
	public static function add_callback(L:State, name:String, fn:Dynamic):Void
	{
		var api:Dynamic = Lua.api;
		var callback = function(LL:Dynamic):Int
		{
			var n:Int = api.lua_gettop(LL);
			var args:Array<Dynamic> = [for (i in 1...n + 1) Convert.fromLua(LL, i)];
			var result:Dynamic = null;
			try
			{
				result = Reflect.callMethod(null, fn, args);
			}
			catch (e:Dynamic)
			{
				trace('Lua callback "$name" failed: $e');
				return 0;
			}
			if (result == null)
				return 0;
			Convert.toLua(LL, result);
			return 1;
		};
		api.lua_pushcfunction(L, callback);
		api.lua_setglobal(L, Lua.str(name));
	}

	public static function remove_callback(L:State, name:String):Void
	{
		Lua.api.lua_pushnil(L);
		Lua.api.lua_setglobal(L, Lua.str(name));
	}
}
