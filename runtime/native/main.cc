#include "node.h"

// A normal PIE child gives DshService a waitable process and MCP a usable process.execPath.
int main(int argc, char** argv) {
    return node::Start(argc, argv);
}
