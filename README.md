## Instalação do e-SUS APS

1. **Obtenha o JAR de instalação**  
   Baixe o arquivo `.jar` no site oficial:  
   [https://sisaps.saude.gov.br/sistemas/esusaps/](https://sisaps.saude.gov.br/sistemas/esusaps/)

2. **Cole o arquivo JAR na pasta do projeto**

3. **Suba os containers com Docker Compose**  
   Execute o comando abaixo no terminal:

   ```sh
   docker compose up -d --build
   ```

4. **Acesse a instalação**  
   Após a conclusão, acesse: (pode demorar até 10m até ficar online)  
   [http://localhost:8080/](http://localhost:8080/)

😊