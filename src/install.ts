import axios from "axios";
import ora from "ora";
import { homedir } from "node:os";
import { join, basename } from "node:path";
import { addPackage } from "./local";

export async function install(url: string, version = 'latest') {
  const name = basename(new URL(url).pathname);
  const filePath = join(homedir(), "Downloads", name);
  const spinner = ora(`Установка ${name}`).start();
  try {
    const { data } = await axios.get(url, {
      responseType: "arraybuffer",
    });

    await Bun.write(join(homedir(), "Downloads", name), data, { createPath: false });
    addPackage(name, version, filePath)

    spinner.succeed(`Установлено ${name}`);
  } catch(error) {
    spinner.fail(`Ошибка установки: ${error instanceof Error ? error.message : String(error)}`)
  }

}
