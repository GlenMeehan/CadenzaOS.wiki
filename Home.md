cd /home/glen/CadenzaOS.wiki

<img src="/home/glen/CadenzaOS.wiki/images/splash.png" alt="CadenzaOS" width="100%">


# Create Home.md with links to your main pages
cat > Home.md << 'EOF'
# CadenzaOS

Welcome to the CadenzaOS wiki.

* [Getting Started](Getting-Started)
* [Architecture](Architecture)
* [API Reference](API-Reference)
EOF

# Also create a custom sidebar so it shows on every page (including Home)
cat > _Sidebar.md << 'EOF'
* [Home](Home)
* [Getting Started](Getting-Started)
* [Architecture](Architecture)
* [API Reference](API-Reference)
EOF

git add Home.md _Sidebar.md
git commit -m "Add Home page and custom sidebar"
git push origin master   
