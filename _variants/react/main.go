package main

import "__MODULE__/cmd"

func main() {
	cmd.GetFrontendFS = getFrontendFS
	cmd.Execute()
}
