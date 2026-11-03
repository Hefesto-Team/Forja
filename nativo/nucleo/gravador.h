#ifndef DEMO_GRAVADOR_H
#define DEMO_GRAVADOR_H

#include <SDL3/SDL.h>

#define GRAV_SINCRONIA_MS 1000

typedef struct Gravador {
  SDL_IOStream *arq;
  SDL_Mutex *trava;
  SDL_Condition *sinal, *vazio;
  SDL_Thread *fio;
  char *fila;
  size_t tam, cap;
  bool escrevendo, fim;
} Gravador;

void grav_abrir(Gravador *g, const char *caminho, const char *nome_do_fio);
void grav_escrever(Gravador *g, const void *dados, size_t n);
void grav_esperar(Gravador *g);
void grav_fechar(Gravador *g);

#endif
