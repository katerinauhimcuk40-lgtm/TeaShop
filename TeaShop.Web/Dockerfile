FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY TeaShop.Data TeaShop.Data
COPY TeaShop.Web TeaShop.Web
RUN dotnet publish TeaShop.Web/TeaShop.Web.csproj -c Release -o /app

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .
ENTRYPOINT ["dotnet", "TeaShop.Web.dll"]
