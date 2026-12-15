// seticon <file> <icon.png> : gives the file Tracker icons (large and mini, and the vector-less ones the drawer and the Deskbar
// show) from a PNG, through BNodeInfo. Needs Vitruvian's libbe. The PNG is read with ffmpeg (as raw BGRA at 32 and 16 pixels).
#include <Application.h>
#include <Bitmap.h>
#include <Entry.h>
#include <File.h>
#include <Node.h>
#include <NodeInfo.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <string>

static BBitmap* Load(const char* png, int size)
{
	char command[1024];
	snprintf(command, sizeof(command), "ffmpeg -v error -i '%s' -vf scale=%d:%d:flags=lanczos -pix_fmt bgra -f rawvideo -", png, size, size);
	FILE* pipe = popen(command, "r");
	if (pipe == NULL)
		return NULL;
	BBitmap* bitmap = new BBitmap(BRect(0, 0, size - 1, size - 1), B_RGBA32);
	const size_t want = (size_t)size * size * 4;
	size_t have = fread(bitmap->Bits(), 1, want, pipe);
	pclose(pipe);
	if (have != want) {
		delete bitmap;
		return NULL;
	}
	return bitmap;
}

int main(int argc, char** argv)
{
	if (argc < 3)
		return 1;
	BApplication app("application/x-vnd.vos-seticon");
	BNode node(argv[1]);
	BNodeInfo info(&node);
	BBitmap* large = Load(argv[2], 32);
	BBitmap* mini = Load(argv[2], 16);
	if (large == NULL || mini == NULL)
		return 2;
	status_t a = info.SetIcon(large, B_LARGE_ICON);
	status_t b = info.SetIcon(mini, B_MINI_ICON);
	printf("large %d mini %d\n", (int)a, (int)b);
	return (a == B_OK && b == B_OK) ? 0 : 3;
}
