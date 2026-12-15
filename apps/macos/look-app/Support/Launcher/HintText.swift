import Foundation

enum HintText {
    enum Launcher {
        static let normal = "Enter 打开  •  Cmd+F 在访达显示  •  Cmd+H 帮助  •  Cmd+/ 命令模式"
        static let command = "Tab 选择命令  •  Cmd+1/2/3/4 切换  •  Enter 执行  •  Esc 返回  •  Cmd+, 设置"
        static let kill = "上下键选择  •  输入名称/PID/端口  •  Cmd+1/2/3/4 切换  •  Y/N 确认"
        static let sys = "系统信息视图  •  Cmd+1/2/3/4 切换  •  Esc 返回"
    }

    enum Settings {
        static let shortcutsTips =
            "提示：输入 \" 浏览全部前缀 | rc\"关键词 查看最近文件/文件夹 | t\"关键词 网页翻译 | tw\"关键词 词典查词 | /kill 强制结束进程"
    }
}
