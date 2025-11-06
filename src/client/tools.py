

from dbt_mcp.mcp.server import DbtMCP


async def get_tools(dbt_mcp: DbtMCP) -> list[dict]:
    mcp_tools = await dbt_mcp.list_tools()
    return [
        {
            "type": "function",
            "name": t.name,
            "description": t.description,
            "parameters": t.inputSchema,
            "strict": False,
        }
        for t in mcp_tools
    ]
