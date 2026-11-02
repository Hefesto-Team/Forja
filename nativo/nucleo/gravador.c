#if !defined(_WIN32)
#define _POSIX_C_SOURCE 200809L
#endif
#include "gravador.h"

#include <stdio.h>

#if !defined(_WIN32)
#include <unistd.h>

static void ao_disco(const Gravador *g) {
#if defined(__APPLE__)
  if (g->fd >= 0)
    fsync((int)g->fd);
#else
  if (g->fd >= 0)
    fdatasync((int)g->fd);
#endif
}

static int SDLCALL sincronizar(void *dado) {
  Gravador *g = dado;
  SDL_LockMutex(g->trava);
  while (!g->fim) {
    if (!g->sujo) {
      SDL_WaitCondition(g->sinal, g->trava);
      continue;
    }
    g->sujo = false;
    SDL_UnlockMutex(g->trava);
    ao_disco(g);
    Uint64 prazo = SDL_GetTicks() + GRAV_SINCRONIA_MS;
    SDL_LockMutex(g->trava);
    for (Uint64 agora = SDL_GetTicks(); !g->fim && agora < prazo; agora = SDL_GetTicks())
      SDL_WaitConditionTimeout(g->sinal, g->trava, (Sint32)(prazo - agora));
  }
  SDL_UnlockMutex(g->trava);
  return 0;
}
#endif

void grav_abrir(Gravador *g, const char *caminho, const char *nome_do_fio) {
  SDL_memset(g, 0, sizeof(*g));
  g->fd = -1;
  if (!caminho || !caminho[0])
    return;
  g->arq = SDL_IOFromFile(caminho, "w");
  if (!g->arq)
    return;
  SDL_PropertiesID p = SDL_GetIOProperties(g->arq);
  FILE *fp = SDL_GetPointerProperty(p, SDL_PROP_IOSTREAM_STDIO_FILE_POINTER, NULL);
  if (fp)
    setvbuf(fp, NULL, _IONBF, 0);
  g->fd = SDL_GetNumberProperty(p, SDL_PROP_IOSTREAM_FILE_DESCRIPTOR_NUMBER, -1);
#if !defined(_WIN32)
  g->trava = SDL_CreateMutex();
  g->sinal = SDL_CreateCondition();
  if (g->trava && g->sinal)
    g->fio = SDL_CreateThread(sincronizar, nome_do_fio, g);
#endif
}

void grav_escrever(Gravador *g, const void *dados, size_t n) {
  if (!g->arq || n == 0)
    return;
  SDL_WriteIO(g->arq, dados, n);
  if (!g->fio)
    return;
  SDL_LockMutex(g->trava);
  if (!g->sujo) {
    g->sujo = true;
    SDL_SignalCondition(g->sinal);
  }
  SDL_UnlockMutex(g->trava);
}

void grav_fechar(Gravador *g) {
  if (g->fio) {
    SDL_LockMutex(g->trava);
    g->fim = true;
    SDL_SignalCondition(g->sinal);
    SDL_UnlockMutex(g->trava);
    SDL_WaitThread(g->fio, NULL);
  }
  if (g->arq) {
    SDL_FlushIO(g->arq);
    SDL_CloseIO(g->arq);
  }
  if (g->sinal)
    SDL_DestroyCondition(g->sinal);
  if (g->trava)
    SDL_DestroyMutex(g->trava);
  SDL_memset(g, 0, sizeof(*g));
  g->fd = -1;
}
