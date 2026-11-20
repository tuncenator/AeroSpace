import AppKit
import Common

struct RenameWorkspaceCommand: Command {
    let args: RenameWorkspaceCmdArgs
    /*conforms*/ let shouldResetClosedWindowsCache = true

    func run(_ env: CmdEnv, _ io: CmdIo) -> BinaryExitCode {
        guard let target = args.resolveTargetOrReportError(env, io) else { return .fail }
        let workspace = target.workspace
        let newWorkspace = Workspace.get(byName: args.newName.val.raw)
        if newWorkspace == workspace { return .succ }
        if !newWorkspace.isEffectivelyEmpty || newWorkspace.isVisible {
            return .fail(io.err("Workspace '\(newWorkspace.name)' already exists"))
        }

        // Workspace names are immutable identifiers. Renaming is moving everything to a new workspace that takes
        // the place of the old one. The containers are moved as a whole, so the layout is preserved
        let focus = globalFocus
        let monitor = workspace.workspaceMonitorInfo
        let isBound = workspace.isVisible ? monitor.setVisibleWorkspace(newWorkspace) : monitor.bindWorkspace(newWorkspace)
        if !isBound {
            return .fail(io.err("Can't rename workspace '\(workspace.name)' to '\(newWorkspace.name)'. workspace-to-monitor-force-assignment doesn't allow it"))
        }
        for child in newWorkspace.children {
            child.unbindFromParent()
        }
        let mostRecentChild = workspace.mostRecentChild
        for child in workspace.children {
            let prevBinding = child.unbindFromParent()
            child.bind(to: newWorkspace, adaptiveWeight: prevBinding.adaptiveWeight, index: INDEX_BIND_LAST)
        }
        mostRecentChild?.markAsMostRecentChild()

        return focus.workspace == workspace
            ? .from(bool: focus.windowOrNil?.focusWindow() ?? newWorkspace.focusWorkspace())
            : .succ
    }
}
