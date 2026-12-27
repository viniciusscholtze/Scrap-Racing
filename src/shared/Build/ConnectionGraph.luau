-- Quem está ligado a quem, por qualquer caminho de conexões. Módulo puro.

local ConnectionGraph = {}

-- Todas as peças ligadas a start, direta ou indiretamente, incluindo ela.
-- links é uma tabela de conexões; de cada uma só importam os ids A e B.
function ConnectionGraph.linkedTo(start: string, links: any): { [string]: boolean }
	local neighbors: { [string]: { string } } = {}
	local function link(from: string, to: string)
		local list = neighbors[from] or {}
		table.insert(list, to)
		neighbors[from] = list
	end
	for _, connection in links do
		link(connection.A, connection.B)
		link(connection.B, connection.A)
	end
	local found = { [start] = true }
	local queue = { start }
	while #queue > 0 do
		local current = table.remove(queue) :: string
		for _, neighbor in neighbors[current] or {} do
			if not found[neighbor] then
				found[neighbor] = true
				table.insert(queue, neighbor)
			end
		end
	end
	return found
end

return ConnectionGraph
