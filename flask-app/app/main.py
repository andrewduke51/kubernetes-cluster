import os
import re

from flask import Flask, render_template

from admin import admin_bp

app = Flask(__name__, template_folder='views')

ORIGIN_ENTRY = {
    'title': 'Why I’m building UNEAT Storage',
    'date': '2026-12-24',
    'date_label': 'December 24, 2026',
    'summary': 'A late move from Alexandria to Williamsburg showed me how hard it can be to rent storage after hours.',
}

@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404

@app.route('/', methods=["GET"])
def index():
    return render_template('landing.html')


@app.route('/aboutme')
def aboutme():
    return render_template('aboutme.html')


@app.route('/portfolio')
def portfolio():
    release = os.environ.get('UNEAT_RELEASE', '')
    if not re.fullmatch(r'1\.[0-9]+', release):
        release = None
    return render_template('portfolio.html', release=release)

@app.route('/build-log')
@app.route('/storage')
def build_log():
    return render_template('build_log.html', entry=ORIGIN_ENTRY)


@app.route('/build-log/why-uneat-storage')
@app.route('/storage/why-uneat-storage')
def storage_origin():
    return render_template('storage_origin.html', entry=ORIGIN_ENTRY)


## BLOG 1 ##
@app.route('/blog1.html')
def blog1():
    return render_template(
        'article.html',
        article_template='blog1.html',
        title='ZooKeeper on Kubernetes',
        description='What went wrong when ZooKeeper moved from virtual machines to containers.',
        part=1,
        image={
            'filename': 'kpluszk.jpeg',
            'alt': 'Kubernetes and Apache ZooKeeper logos',
            'width': 1254,
            'height': 379,
        },
    )

## BLOG 2 ##
@app.route('/blog2.html')
def blog2():
    return render_template(
        'article.html',
        article_template='blog2.html',
        title='Set ZooKeeper’s myid declaratively',
        description='Derive the ZooKeeper ID from the StatefulSet pod’s hostname at startup.',
        part=2,
        image={
            'filename': 'im_vs_decl.jpeg',
            'alt': 'Imperative and declarative approaches illustrated side by side',
            'width': 1590,
            'height': 872,
        },
    )

# Register the admin blueprint with the app
app.register_blueprint(admin_bp)

@app.route('/proxy_client')
def proxy_client():
    return render_template('proxy_client.html')

if __name__ == "__main__":
    port = int(os.environ.get('PORT', 5000))
    app.run(debug=True, host='0.0.0.0', port=port)
