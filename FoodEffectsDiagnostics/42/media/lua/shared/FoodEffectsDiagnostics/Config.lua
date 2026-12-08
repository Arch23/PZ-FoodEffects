-- Edit only for a disposable test, then restart every participating game process.
FoodEffectsDiagnosticsConfig = {
    consumption = false,
    -- Temporary read-only SP capture for the vanilla meal validation.
    mealHappiness = false,
    -- Enable for the disposable protein multiplayer series. Requires both mods.
    proteinCapacityTrace = false,
    -- Trace seated endurance and the optional carbohydrate effect. Reset after FE-020 capture.
    enduranceRecoveryTrace = false,
    -- Disposable SP item spawn. Reset after the test.
    spawnSinglePlayerTestItem = false,
    singlePlayerTestItemType = "Base.Salami",
    durationObservation = false,
    evolvedRecipe = false,
    pairedMealSnapshot = false,
    pairedMealType = "Base.Salad",
    persistenceTransport = false,
    offlineExpiry = false,
    -- Disposable presentation test. Enable on the client and MP server.
    syntheticPresentation = false,
    -- Enable for a disposable multiplayer test. The server chooses the fixture.
    giveTestItems = false,
    testItemType = "Base.BeefJerky",
    testItemCount = 3,
    -- Optional contiguous array of { itemType = "Module.Item", count = N }.
    -- When nil, the single-item settings above remain in use.
    testItemKit = nil,
    capacity = false,
    -- Requires capacity=true. Disposable characters only; the probe holds
    -- a temporary scalar across ticks before attempting restoration.
    capacityMutation = false,
    -- Server must explicitly enable this as well; requests require the
    -- vanilla debug capability and always target the requesting player.
    capacityMutationServer = false,
    capacityMutationDelta = 1.25,
    -- Automatic, one-attempt-per-server-process experiment; disposable server
    -- and character only. Both flags above are also required. Set an exact
    -- test account locally; never commit a real account name.
    capacityAutoServer = false,
    capacityAutoUsername = nil,
    -- Independent server-only baseline observer. Set an exact test account
    -- locally. This observer skips if a server mutation probe is enabled.
    capacityReadOnlyServer = false,
    capacityReadOnlyUsername = nil,
    moodle = false
}
