local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FireWork = require(ReplicatedStorage.SourceCode.Core.Utilities.FireWork)

local TestClients = {}


function TestClients:Init()
    task.wait(4)
      FireWork.StartPlayerFireWork(3)
end

return TestClients