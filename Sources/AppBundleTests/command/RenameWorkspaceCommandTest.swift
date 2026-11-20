@testable import AppBundle
import Common
import Testing

@MainActor
@Suite(.serializedGlobally)
struct RenameWorkspaceCommandTest {
    init() { setUpWorkspacesForTests() }

    @Test func testParse() {
        assertEquals(parseCommand("rename-workspace").errorOrNil, "ERROR: Argument '<new-name>' is mandatory")
        testParseSingleCommandSucc("rename-workspace foo", RenameWorkspaceCmdArgs(rawArgs: []).with(\.newName, .initialized(.parse("foo").getOrDie())))
        assertEquals(parseCommand("rename-workspace -- prev").errorOrNil, "ERROR: 'prev' is a reserved workspace name")
    }

    @Test func testPreserveLayout() async {
        let workspaceA = Workspace.get(byName: "a").apply {
            $0.rootTilingContainer.apply {
                TestWindow.new(id: 1, parent: $0, adaptiveWeight: 3)
                TilingContainer.newVTiles(parent: $0, adaptiveWeight: 1).apply {
                    TestWindow.new(id: 2, parent: $0)
                    assertTrue(TestWindow.new(id: 3, parent: $0).focusWindow())
                }
            }
            TestWindow.new(id: 4, parent: $0.floatingWindowsContainer)
        }

        let result = await parseCommand("rename-workspace b").cmdOrDie.run(.defaultEnv, .emptyStdin)
        assertEquals(result.exitCode.rawValue, 0)
        let workspaceB = Workspace.get(byName: "b")
        #expect(workspaceA.isEffectivelyEmpty)
        assertEquals(
            workspaceB.layoutDescription,
            .workspace([.h_tiles([.window(1), .v_tiles([.window(2), .window(3)])]), .floatingWindowsContainer([.window(4)])]),
        )
        assertEquals(workspaceB.rootTilingContainer.children.first?.hWeight, 3)
        assertEquals(globalFocus.workspace, workspaceB)
        assertEquals(globalFocus.windowOrNil?.windowId, 3)
        #expect(workspaceB.isVisible)
        #expect(!workspaceA.isVisible)
    }

    @Test func testRenameToExistingWorkspace() async {
        let workspaceA = Workspace.get(byName: "a").apply {
            assertTrue(TestWindow.new(id: 1, parent: $0.rootTilingContainer).focusWindow())
        }
        Workspace.get(byName: "b").rootTilingContainer.apply {
            TestWindow.new(id: 2, parent: $0)
        }

        let result = await parseCommand("rename-workspace b").cmdOrDie.run(.defaultEnv, .emptyStdin)
        assertEquals(result.exitCode.rawValue, 2)
        assertEquals(result.stderr, ["Workspace 'b' already exists"])
        assertEquals(workspaceA.layoutDescription, .workspace([.h_tiles([.window(1)])]))
        assertEquals(globalFocus.workspace, workspaceA)
    }

    @Test func testRenameNonFocusedWorkspace() async {
        let workspaceA = Workspace.get(byName: "a").apply {
            assertTrue(TestWindow.new(id: 1, parent: $0.rootTilingContainer).focusWindow())
        }
        Workspace.get(byName: "b").rootTilingContainer.apply {
            TestWindow.new(id: 2, parent: $0)
        }

        let result = await parseCommand("rename-workspace --workspace b c").cmdOrDie.run(.defaultEnv, .emptyStdin)
        assertEquals(result.exitCode.rawValue, 0)
        assertEquals(Workspace.get(byName: "c").layoutDescription, .workspace([.h_tiles([.window(2)])]))
        #expect(Workspace.get(byName: "b").isEffectivelyEmpty)
        assertEquals(globalFocus.workspace, workspaceA)
        assertEquals(globalFocus.windowOrNil?.windowId, 1)
    }
}
