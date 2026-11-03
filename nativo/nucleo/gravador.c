#include "gravador.h"

#include <stdio.h>

static int SDLCALL gravar(void *dado) {
  Gravador *g = dado;
  char *lote = NULL;
  size_t cap_lote = 0;
  bool no_nucleo = false;
  Uint64 proxima = 0;
  SDL_LockMutex(g->trava);
  for (;;) {
    if (g->tam > 0) {
      char *cheio = g->fila;
      size_t n = g->tam, cap = g->cap;
      g->fila = lote;
      g->cap = cap_lote;
      g->tam = 0;
      lote = cheio;
      cap_lote = cap;
      g->escrevendo = true;
      SDL_UnlockMutex(g->trava);
      SDL_WriteIO(g->arq, lote, n);
      no_nucleo = true;
      SDL_LockMutex(g->trava);
      g->escrevendo = false;
      SDL_BroadcastCondition(g->vazio);
      continue;
    }
    if (g->fim)
      break;
    Uint64 agora = SDL_GetTicks();
    if (no_nucleo && agora >= proxima) {
      SDL_UnlockMutex(g->trava);
      SDL_FlushIO(g->arq);
      no_nucleo = false;
      proxima = SDL_GetTicks() + GRAV_SINCRONIA_MS;
      SDL_LockMutex(g->trava);
      continue;
    }
    if (no_nucleo)
      SDL_WaitConditionTimeout(g->sinal, g->trava, (Sint32)(proxima - agora));
    else
      SDL_WaitCondition(g->sinal, g->trava);
  }
  SDL_UnlockMutex(g->trava);
  SDL_free(lote);
  return 0;
}

void grav_abrir(Gravador *g, const char *caminho, const char *nome_do_fio) {
  SDL_memset(g, 0, sizeof(*g));
  if (!caminho || !caminho[0])
    return;
  g->arq = SDL_IOFromFile(caminho, "w");
  if (!g->arq)
    return;
  FILE *fp = SDL_GetPointerProperty(SDL_GetIOProperties(g->arq), SDL_PROP_IOSTREAM_STDIO_FILE_POINTER, NULL);
  if (fp)
    setvbuf(fp, NULL, _IONBF, 0);
  g->trava = SDL_CreateMutex();
  g->sinal = SDL_CreateCondition();
  g->vazio = SDL_CreateCondition();
  if (g->trava && g->sinal && g->vazio)
    g->fio = SDL_CreateThread(gravar, nome_do_fio, g);
}

void grav_escrever(Gravador *g, const void *dados, size_t n) {
  if (!g->arq || n == 0)
    return;
  if (!g->fio) {
    SDL_WriteIO(g->arq, dados, n);
    return;
  }
  SDL_LockMutex(g->trava);
  if (g->tam + n > g->cap) {
    size_t cap = g->cap ? g->cap : 4096;
    while (cap < g->tam + n)
      cap *= 2;
    char *maior = SDL_realloc(g->fila, cap);
    if (!maior) {
      SDL_UnlockMutex(g->trava);
      return;
    }
    g->fila = maior;
    g->cap = cap;
  }
  SDL_memcpy(g->fila + g->tam, dados, n);
  g->tam += n;
  SDL_SignalCondition(g->sinal);
  SDL_UnlockMutex(g->trava);
}

void grav_esperar(Gravador *g) {
  if (!g->fio)
    return;
  SDL_LockMutex(g->trava);
  while (g->tam > 0 || g->escrevendo)
    SDL_WaitCondition(g->vazio, g->trava);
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
  if (g->vazio)
    SDL_DestroyCondition(g->vazio);
  if (g->sinal)
    SDL_DestroyCondition(g->sinal);
  if (g->trava)
    SDL_DestroyMutex(g->trava);
  SDL_free(g->fila);
  SDL_memset(g, 0, sizeof(*g));
}
