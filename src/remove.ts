import { homedir } from "node:os"
import { join, basename } from "node:path"
import ora from "ora"
import { removePackage } from "./local"

export async function remove(url: string) {
  const name = basename(new URL(url).pathname);
  const spinner = ora(`Удаление ${name}`).start();

  try {
    await Bun.file(join(homedir(), "Downloads", name)).delete();
    removePackage(name)
    spinner.succeed(`Удалено ${name}`);
  } catch (error) {
    spinner.fail(`Ошибка удаления ${name}`);
    throw error;
  }
}
