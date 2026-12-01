package llua;

/** Haxe <-> Lua values for the browser Lua (see Lua.hx). */
class Convert
{
	public static function toLua(L:State, v:Dynamic):Bool
	{
		var api:Dynamic = Lua.api;
		api.lua_checkstack(L, 4); // room for this value (and a table being filled)
		if (v == null)
			api.lua_pushnil(L);
		else if (Std.isOfType(v, Bool))
			api.lua_pushboolean(L, v);
		else if (Std.isOfType(v, Float))
		{
			var f:Float = v;
			// whole numbers go in as Lua integers, so "note"..1 is "note1" like in LuaJIT
			if (Math.isFinite(f) && Math.ffloor(f) == f && Math.abs(f) < 9007199254740991)
				api.lua_pushinteger(L, f);
			else
				api.lua_pushnumber(L, f);
		}
		else if (Std.isOfType(v, String))
			api.lua_pushstring(L, Lua.str(v));
		else if (Std.isOfType(v, Array))
		{
			var a:Array<Dynamic> = v;
			api.lua_createtable(L, a.length, 0);
			for (i in 0...a.length)
			{
				toLua(L, a[i]);
				api.lua_rawseti(L, -2, i + 1);
			}
		}
		else if (Std.isOfType(v, haxe.ds.StringMap))
		{
			var m:haxe.ds.StringMap<Dynamic> = v;
			api.lua_createtable(L, 0, 0);
			for (k in m.keys())
			{
				toLua(L, m.get(k));
				api.lua_setfield(L, -2, Lua.str(k));
			}
		}
		else if (Reflect.isFunction(v))
			api.lua_pushnil(L);
		else if (Reflect.isObject(v) && Type.getClass(v) == null)
		{
			api.lua_createtable(L, 0, 0);
			for (k in Reflect.fields(v))
			{
				toLua(L, Reflect.field(v, k));
				api.lua_setfield(L, -2, Lua.str(k));
			}
		}
		else
		{
			api.lua_pushnil(L);
			return false;
		}
		return true;
	}

	public static function fromLua(L:State, idx:Int):Dynamic
	{
		var api:Dynamic = Lua.api;
		var top:Int = api.lua_gettop(L);
		if (idx == 0)
			idx = -1; // Psych passes pcall's status (0) here: it means the returned value on top
		if ( (idx > 0 ? idx > top : -idx > top))
			return null;
		switch (api.lua_type(L, idx))
		{
			case Lua.LUA_TBOOLEAN:
				return api.lua_toboolean(L, idx);
			case Lua.LUA_TNUMBER:
				return api.lua_tonumber(L, idx);
			case Lua.LUA_TSTRING:
				return api.lua_tojsstring(L, idx);
			case Lua.LUA_TTABLE:
				return fromTable(L, idx);
			default:
				return null;
		}
	}

	static function fromTable(L:State, idx:Int):Dynamic
	{
		var api:Dynamic = Lua.api;
		if (idx < 0)
			idx = api.lua_gettop(L) + idx + 1;
		var keys:Array<Dynamic> = [];
		var values:Array<Dynamic> = [];
		api.lua_pushnil(L);
		while (api.lua_next(L, idx) != 0)
		{
			var kt:Int = api.lua_type(L, -2);
			keys.push(kt == Lua.LUA_TNUMBER ? api.lua_tonumber(L, -2) : (kt == Lua.LUA_TSTRING ? api.lua_tojsstring(L, -2) : null));
			values.push(fromLua(L, -1));
			api.lua_pop(L, 1);
		}
		// 1..n keys -> Array, anything else -> object
		var isArray = true;
		for (i in 0...keys.length)
			if (!Std.isOfType(keys[i], Float) || keys.indexOf(i + 1) == -1)
			{
				isArray = false;
				break;
			}
		if (isArray)
		{
			var arr:Array<Dynamic> = [];
			for (i in 0...keys.length)
				arr[Std.int(keys[i]) - 1] = values[i];
			return arr;
		}
		var obj:Dynamic = {};
		for (i in 0...keys.length)
			if (keys[i] != null)
				Reflect.setField(obj, Std.string(keys[i]), values[i]);
		return obj;
	}
}
