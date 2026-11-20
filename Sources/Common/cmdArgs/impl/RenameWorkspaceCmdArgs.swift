public struct RenameWorkspaceCmdArgs: CmdArgs {
    /*conforms*/ public var commonState: CmdArgsCommonState
    public init(rawArgs: StrArrSlice) { self.commonState = .init(rawArgs) }
    public static let parser: CmdParser<Self> = .init(
        kind: .renameWorkspace,
        help: rename_workspace_help_generated,
        flags: [
            "--workspace": workspaceSubArgParser(),
        ],
        posArgs: [
            doubleDashArg(mandatory: false),
            newMandatoryPosArgParser(\.newName, parseWorkspaceName, placeholder: "<new-name>"),
        ],
    )

    public var newName: Lateinit<WorkspaceName> = .uninitialized
}
