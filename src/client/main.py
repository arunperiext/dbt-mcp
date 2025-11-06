
# from dotenv import load_dotenv
# load_dotenv()



import asyncio
import json
from client.tools import get_tools
from dbt_mcp.config.config import load_config
from dbt_mcp.mcp.server import create_dbt_mcp

TOOL_RESPONSE_TRUNCATION = 100  # set to None for no truncation
config = load_config()



async def main():
    dbt_mcp = await create_dbt_mcp(config)
    available_tools = await get_tools(dbt_mcp)
    tool_map = {t['name']: t for t in available_tools}
    tools_str = "\n".join(
        [
            f"- {t['name']}({', '.join(t['parameters']['properties'].keys())})"
            for t in available_tools
        ]
    )
    print(f"Available tools:\n{tools_str}")
    print("Type the tool name and arguments as JSON. Example: run(\"my_model\", false, null)")
    while True:
        user_input = input("user > ").strip()
        if not user_input:
            continue
        if user_input.lower() in {"exit", "quit"}:
            print("Exiting.")
            break
        # Parse tool name and arguments
        if "(" not in user_input or not user_input.endswith(")"):
            print("Invalid input. Use: tool_name(arg1, arg2, ...)")
            continue
        tool_name, arg_str = user_input.split("(", 1)
        tool_name = tool_name.strip()
        arg_str = arg_str[:-1]  # remove closing )
        args = []
        if arg_str.strip():
            try:
                # Wrap in [] to parse as JSON array
                args = json.loads(f"[{arg_str}]")
            except Exception as e:
                print(f"Error parsing arguments: {e}")
                continue
        if tool_name not in tool_map:
            print(f"Unknown tool: {tool_name}")
            continue
        tool = tool_map[tool_name]
        param_names = list(tool['parameters']['properties'].keys())
        if len(args) != len(param_names):
            print(f"{tool_name} expects {len(param_names)} arguments: {param_names}")
            continue
        params = dict(zip(param_names, args))
        try:
            result = await dbt_mcp.call_tool(tool_name, params)
            result_str = str(result)
            if TOOL_RESPONSE_TRUNCATION and len(result_str) > TOOL_RESPONSE_TRUNCATION:
                print(result_str[:TOOL_RESPONSE_TRUNCATION] + " [TRUNCATED]...")
            else:
                print(result_str)
        except Exception as e:
            print(f"Error calling tool: {e}")


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        print("\nExiting.")
